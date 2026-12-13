"""Build fitted clothed adult meshes for the EarthWalk vertex animator.

Run offline. See README.md for the pinned, public-domain source assets.
Only the clipped, posed and reduced game meshes are shipped.
"""
import hashlib
import json
from pathlib import Path
import re
import struct
import subprocess
import sys
import zipfile
import zlib

import numpy as np
from scipy.spatial import cKDTree
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from accessories import Kit

SRC = Path(sys.argv[1]).resolve()
PACK = zipfile.ZipFile(SRC / 'system.zip')
OUT = Path('game/art/cast')
WORK = SRC / 'work'
WORK.mkdir(exist_ok=True)
OUT.mkdir(exist_ok=True, parents=True)
SCRIPT = Path(__file__).resolve().parent
# Adult mix, skin, clothes, shoes, haircut, eyebrow, eye colour.
CAST = [
    ('cm:85 am:15', 'young_caucasian_male2', 'male_casualsuit05', '05', 'short02', '004', 'bluegreen'),
    ('cf:80 sf:20', 'young_caucasian_female', 'female_casualsuit01', '06', 'ponytail01', '002', 'brown'),
    ('om:56 cm:44', 'middleage_caucasian_male', 'male_casualsuit03', '01', 'short04', '001', 'grey'),
    ('am:88 cm:12', 'young_african_male', 'male_casualsuit06', '02', 'afro01', '006', 'brown'),
    ('sf:85 cf:15', 'young_asian_female', 'male_casualsuit05', '05', 'bob01', '003', 'brownlight'),
    ('cf:60 of:40', 'middleage_caucasian_female', 'male_casualsuit01', '02', 'short03', '010', 'green'),
    ('sm:72 cm:28', 'middleage_asian_male', 'male_elegantsuit01', '04', 'short01', '006', 'brown'),
    ('af:58 cf:42', 'young_african_female', 'female_sportsuit01', '05', 'braid01', '008', 'brown'),
]


def parse_obj(data):
    verts, uv, triangles, joints = [], [], [], {}
    group = ''
    for line in data.splitlines():
        if line.startswith('v '):
            verts.append(list(map(float, line.split()[1:4])))
        elif line.startswith('vt '):
            u, v = map(float, line.split()[1:3])
            uv.append([u, 1-v])
        elif line.startswith('g '):
            group = line.split()[1]
        elif line.startswith('f '):
            face = [[int(x)-1 for x in p.split('/')[:2]] for p in line.split()[1:]]
            if group.startswith('joint-'):
                joints.setdefault(group[6:], set()).update(i[0] for i in face)
                continue
            if group.startswith('helper-'):
                continue
            for i in range(2, len(face)):
                triangles.append([face[0], face[i-1], face[i]])
    return np.array(verts), np.array(uv), np.array(triangles), {k: sorted(v) for k, v in joints.items()}


BASE, UV, BODY, BONES = parse_obj((SRC / 'base.obj').read_text())


def sculpt(recipe):
    p = BASE.copy()
    for item in recipe.split():
        key, ratio = item.split(':')
        origin = dict(c='caucasian', a='african', s='asian', o='caucasian')[key[0]]
        style = 'male' if key[1] == 'm' else 'female'
        age = 'old' if key[0] == 'o' else 'young'
        delta = np.loadtxt(SRC / f'{origin}-{style}-{age}.target.gz')
        p[delta[:, 0].astype(int)] += delta[:, 1:]*float(ratio)*.01
    return p


def find(prefix, suffix):
    return next(k for k in PACK.namelist() if k.startswith(prefix+'/') and k.endswith(suffix))


def fit(asset, body, hidden):
    mh = PACK.read(find(asset,'.mhclo')).decode()
    obj = PACK.read(find(asset,'.obj')).decode()
    points, uv, faces, _ = parse_obj(obj)
    scale = np.ones(3)
    for axis, first, last, distance in re.findall(r'([xyz])_scale +(\d+) +(\d+) +([\d.]+)', mh):
        j = 'xyz'.index(axis)
        scale[j] = abs(body[int(first),j]-body[int(last),j])/float(distance)
    data = mh.split('\nverts ',1)[1].split('\n',1)[1].split('\n\n',1)[0]
    rows = [line.split() for line in data.splitlines() if line.strip() and line.lstrip()[0].isdigit()]
    assert len(rows)==len(points), (asset,len(points),len(rows))
    table = np.array([r if len(r)==9 else [r[0],0,0,1,0,0,0,0,0] for r in rows],float)
    coords = body[table[:,:3].astype(int)]
    points = (coords*table[:,3:6,None]).sum(axis=1)+table[:,6:]*scale
    if 'delete_verts' in mh:
        for a,b in re.findall(r'(\d+)(?:\s*-\s*(\d+))?', mh.split('delete_verts',1)[1]):
            hidden[int(a):int(b or a)+1]=True
    skin = (WEIGHTS[table[:,:3].astype(int)]*table[:,3:6,None]).sum(axis=1)
    return points,uv,faces,skin


# Retarget vendor helper bones once at import time. In game each limb is
# controlled by the existing four signed joint channels + a head channel.
LIMBS = ['upperarm','lowerarm','hand','thigh','calf','foot']
WEIGHTS = np.zeros((len(BASE),13))
for name, entries in json.loads((SRC/'weights.json').read_text())['weights'].items():
    if not entries:
        continue
    slot = 0
    if name.endswith(('_l','_r')) and not name.startswith('clavicle'):
        part = name.split('_')[0]
        if part in ['thumb','index','middle','ring','pinky']:
            part='hand'
        if part=='ball':
            part='foot'
        slot = 1+LIMBS.index(part)+6*int(name.endswith('_r'))
    ids, weights = np.array(entries).T
    WEIGHTS[ids.astype(int),slot] += weights
WEIGHTS /= np.maximum(WEIGHTS.sum(axis=1,keepdims=True),.0001)


def unit(v):
    return v/np.maximum(.0000001,np.linalg.norm(v,axis=-1,keepdims=True))


def rotate(src, dst):
    a, b = unit(np.array(src)),unit(np.array(dst))
    x,y,z = np.cross(a,b)
    k = np.array([[0,-z,y],[z,0,-x],[-y,x,0]])
    return np.eye(3)+k+k@k/(1+np.dot(a,b))


def smooth(x):
    t=np.clip(x,0,1)
    return t*t*(3-2*t)


def occlusion(triangles, p, normals, indices):
    """Integrate the nearest oriented disks over the normal hemisphere."""
    values=np.ones(len(p))
    centers, axes, area, tree=triangles
    for ix in np.array_split(indices,1+len(indices)//1600):
        distance, near=tree.query(p[ix],k=60)
        orient=(centers[near]-p[ix,None])/np.maximum(.00001,distance[:,:,None])
        facing=np.maximum(0.,np.sum(orient*normals[ix,None],axis=2)-.027)
        back=np.clip(-np.sum(orient*axes[near],axis=2),.04,1.)
        form=area[near]/(np.pi*distance**2+area[near]+1.e-8)
        shadow=(facing*back*form*smooth(1.-distance/.18)).sum(axis=1)
        values[ix]=np.maximum(.61,1.-shadow*.69)
    return values


class Actor:
    def __init__(self, k):
        self.k=k
        self.body=sculpt(CAST[k][0])
        self.marks={name:self.body[idx].mean(axis=0) for name,idx in BONES.items()}
        self.parts=[]
        self.textures={}
        self.transforms=[(np.eye(3),np.zeros(3))]
        self.female=CAST[k][0][1]=='f'
        for key,side in [('l',1),('r',-1)]:
            sh,el,wr,fn,hp,kn,an = (self.marks[key+'-'+label] for label in
                    ['shoulder','elbow','hand','finger-3-1','upper-leg','knee','ankle'])
            def segment(a,b,at,direction):
                rot=rotate(b-a,direction)
                self.transforms.append((rot,at-rot@a))
                return at+rot@(b-a)
            elbow=segment(sh,el,sh,[side*.235,-1,-.08])
            wrist=segment(el,wr,elbow,[side*.02,-1,.185])
            segment(wr,fn,wrist,[-side*.06,-1,.20])
            knee=segment(hp,kn,hp,[-side*.03,-1,.08])
            ankle=segment(kn,an,knee,[side*.02,-1,-.095])
            self.transforms.append((np.eye(3),ankle-an))

    def pose(self,p,skin):
        result=np.zeros_like(p)
        for i,(rot,t) in enumerate(self.transforms):
            result += ((p@rot.T)+t)*skin[:,i,None]
        absent=skin.sum(axis=1)<.001
        result[absent]=p[absent]
        return result

    def add(self, key, asset, source, hidden):
        if asset:
            p,uv,f,skin=fit(asset,self.body,hidden)
        else:
            p,uv,f,skin=self.body,UV,BODY,WEIGHTS
            f=f[~hidden[f[:,:,0]].any(axis=1)]
        if key in ('hair','brow','lash','eye'):
            skin=np.zeros_like(skin)
            skin[:,0]=1
        points=self.pose(p,skin)
        if key=='shoes':
            self.sole=points[:,1].min()
            # Keep just the portion of the socks below the trouser cuff.
            socks=points[f[:,:,0],1].min(axis=1)>self.sole+1.20
            f=f[~socks]
        self.parts.append((key,points,uv,f,skin))
        path=WORK/(key+'.png')
        path.write_bytes(PACK.read(source))
        self.textures[key]=str(path)

    def dress(self):
        _,skin,suit,shoe,hair,brow,eye=CAST[self.k]
        hidden=np.zeros(len(self.body),bool)
        for key,asset in [('coat','clothes/'+suit),('shoes','clothes/shoes'+shoe),
                          ('hair','hair/'+hair),('brow','eyebrows/eyebrow'+brow),
                          ('lash','eyelashes/eyelashes02')]:
            name=find(asset,'diffuse.png' if key in ('coat','shoes','hair') else '.png')
            self.add(key,asset,name,hidden)
        self.add('eye','eyes/high-poly','eyes/materials/'+eye+'_eye.png',hidden)
        self.add('skin',None,find('skins/'+skin,'.png'),hidden)
        # Normalize landmarks to the procedural animation rig. Keep shoes in
        # contact with the same surface for short and tall body shapes.
        self.top=self.body[:13378,1].max()
        self.scale=1.77/(self.top-self.sole)

    def pack(self):
        desc=[]
        # Bake the local occlusion from hands, clothes, footwear and head
        # together. Leave eye, lash and eyebrow cards out of the integral.
        facets=np.concatenate([v[f[:,:,0]] for key,v,_,f,_ in self.parts
                               if key in ('skin','coat','shoes','hair')])
        facets=(facets-[0,self.sole,.18])*[-self.scale,self.scale,-self.scale]
        centers=facets.mean(axis=1)
        cross=np.cross(facets[:,1]-facets[:,0],facets[:,2]-facets[:,0])
        samples=centers,unit(cross),np.linalg.norm(cross,axis=1)*.5,cKDTree(centers)
        for key,orig,uv,tri,skin in self.parts:
            p=orig.copy()
            p[:,1]-=self.sole
            p[:,2]-=.18
            p*=np.array([-self.scale,self.scale,-self.scale])
            if key=='skin':
                # Gather the open fingers slightly and curl the fingertips
                # towards the palm. Preserve the wrist, thumb and nails.
                relax=smooth((.838-p[:,1])/.108)*smooth((np.abs(p[:,0])-.14)/.044)
                p[:,2]+=relax*(-.044-p[:,2])*.39
                p[:,0]-=np.sign(p[:,0])*relax**2*.013
                p[:,1]+=relax**2*.012
            arm_l,leg_l,arm_r,leg_r=(skin[:,i:i+3].sum(axis=1) for i in [1,4,7,10])
            leg=leg_l+leg_r
            arm=arm_l+arm_r
            mix=np.clip(leg+arm,0.,1.)
            joint=np.where(arm>leg, np.where(arm_l>arm_r,-2,2),np.where(leg_l>leg_r,-1,1))
            if key=='skin':
                head=p[:,1]>1.48
                joint[head]=3
                mix[head]=smooth((p[head,1]-1.48)/.086)
            elif key in ('hair','brow','lash','eye'):
                joint[:]=3
                mix[:]=1.
            joint[mix<.002]=0
            blink=np.zeros(len(p))
            if key in ('skin','lash'):
                for side in ['l','r']:
                    center=self.marks[side+'-upperlid']-[0,.035,.219]
                    d=(orig-center)/np.array([.205,.061,.073])
                    blink=np.maximum(blink,np.exp(-np.sum(d**2,axis=1)))
            attrs=np.stack([joint,mix,blink],axis=1)
            indices=tri[:,:,0]
            a,b,c=p[indices].transpose((1,0,2))
            normals=np.zeros_like(p)
            fn=np.cross(b-a,c-a)
            for j in range(3):
                np.add.at(normals,indices[:,j],fn)
            normals=unit(normals)
            # Split UV seams without splitting smooth normals. The face uses a
            # dedicated high-texel-density island in the lower right.
            tile=uv[tri[:,:,1]]
            face=np.all((tile[:,:,0]>.685)&(tile[:,:,1]>.331)&(tile[:,:,1]<.67),axis=1) if key=='skin' else np.zeros(len(tri),bool)
            pairs=np.concatenate([tri, np.broadcast_to(face[:,None,None],(len(tri),3,1))],axis=2)
            uniq,remap=np.unique(pairs.reshape(-1,3),axis=0,return_inverse=True)
            v,t,h=uniq.T
            tex=uv[t].copy()
            tex[h>0]=(tex[h>0]-[.68,.32])/[.32,.36]
            top=np.zeros(len(p))
            if key=='coat':
                links=coo_matrix((np.ones(len(indices)*2),(indices[:,:2].flatten(),indices[:,1:].flatten())),shape=(len(p),len(p)))
                count,groups=connected_components(links,directed=False)
                for group in range(count):
                    part=groups==group
                    if p[part,1].max()>1.16:
                        top[part]=1
            ao=np.ones(len(p))
            if key in ('skin','coat','shoes','hair'):
                ao=occlusion(samples,p,normals,np.unique(v))
                # Keep detail, suppress single-vertex outliers.
                a0,b0=indices.flatten(),indices[:,[1,2,0]].flatten()
                avg=np.bincount(a0,ao[b0],minlength=len(ao))/np.maximum(1,np.bincount(a0,minlength=len(ao)))
                ao=ao*.61+avg*.39
            data=np.column_stack([p[v],normals[v],tex,h+2*top[v],attrs[v],ao[v]])
            assert np.isfinite(data).all()
            base=WORK/key
            data.astype('<f4').tofile(base.with_suffix('.v'))
            remap.reshape(-1,3)[:,::-1].astype('<u4').tofile(base.with_suffix('.i'))
            desc.append(key)
        if Kit().write(self.k,self,WORK):
            desc.append('kit')
        return {'kind':self.k,'parts':desc,'textures':self.textures}


def build(k):
    a=Actor(k)
    a.dress()
    manifest=a.pack()
    (WORK/'manifest.json').write_text(json.dumps(manifest))
    subprocess.run(['node',str(SCRIPT/'pack.mjs'),str(WORK)],check=True)
    out=OUT/f'{k}.ewp'
    texture=(WORK/'out.webp').read_bytes()
    raw=(WORK/'out.mesh').read_bytes()
    out.write_bytes(b'EWP2'+struct.pack('<II',len(texture),len(raw))+texture+zlib.compress(raw,9))
    print(k,CAST[k][2],len(texture),out.stat().st_size,flush=True)


if __name__=='__main__':
    assert hashlib.sha256((SRC/'system.zip').read_bytes()).hexdigest()=='b542127a8e25547c7c29c19f2d1d2adb9a664c80396ecd694095dbc8028a0107'
    for kind in map(int,sys.argv[2:] or range(len(CAST))):
        build(kind)
