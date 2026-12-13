"""Original small props, all in metres, attached to the same animated surface."""
import numpy as np
from math import sin, cos, pi


def normal(v):
    return v/max(1e-8,np.linalg.norm(v))


def shape(x,exponent):
    return np.copysign(abs(x)**exponent,x)


class Kit:
    def __init__(self):
        self.vertices=[]
        self.indices=[]
        self.joint=0

    def rings(self,rows,rgb):
        tint=np.frombuffer(bytes.fromhex(rgb),dtype=np.uint8)/255.
        start=len(self.vertices)
        n=len(rows[0])
        for j,row in enumerate(rows):
            for i,v in enumerate(row):
                side=row[(i+1)%n]-row[i-1]
                up=rows[min(j+1,len(rows)-1)][i]-rows[max(j-1,0)][i]
                norm=normal(np.cross(up,side))
                if np.dot(norm,v-row.mean(axis=0))<0:
                    norm*=-1
                self.vertices.append([*v,*norm,*tint,self.joint,1.,0.])
                if j:
                    a=start+j*n+i
                    b=start+j*n+(i+1)%n
                    self.indices.extend([a-n,b-n,b,a-n,b,a])

    def shape(self,x,z,rows,rgb,expo=.46,n=16):
        loop=np.arange(n)*2*pi/n
        rings=[]
        for row in rows:
            y,w,t=row[:3]
            dz=row[3] if len(row)>3 else 0.
            rings.append(np.array([[x+w*shape(cos(a),expo),y,z+dz+t*shape(sin(a),expo)] for a in loop]))
        self.rings(rings,rgb)

    def tube(self,points,rgb,w,t=None,up=(0,1,0),n=6):
        p=np.array(points)
        rings=[]
        for j,v in enumerate(p):
            d=normal(p[min(j+1,len(p)-1)]-p[max(0,j-1)])
            b=normal(np.cross(d,up))
            if np.linalg.norm(b)<.1:
                b=normal(np.cross(d,[0,0,1]))
            normal2=np.cross(b,d)
            rings.append(np.array([v+b*w*cos(i*2*pi/n)+normal2*(t or w)*sin(i*2*pi/n) for i in range(n)]))
        self.rings(rings,rgb)

    def pad(self,x,y,z,w,h,t,rgb):
        steps=[(-.5,.15),(-.485,.93),(-.4,1),(.4,1),(.485,.93),(.5,.15)]
        self.shape(x,z,[(y+u*h,w*r*.5,t*r*.5) for u,r in steps],rgb,.3,12)

    def pack(self):
        # Roll top commuter pack, independent seam piping and webbing.
        canvas,nylon,leather,metal='274357','152733','a2693e','b5b9aa'
        self.shape(0,.20,[(.955,.019,.017),(.961,.121,.056),(.99,.145,.091),
            (1.07,.158,.10),(1.294,.149,.092),(1.365,.138,.075),
            (1.39,.109,.052),(1.396,.018,.006)],canvas)
        self.shape(0,.20,[(.946,.018,.014),(.954,.122,.059),(.98,.148,.091),
            (1.019,.155,.099)],nylon)
        self.tube([(-.065,1.34,.178),(-.048,1.421,.162),(-.031,1.44,.16),
            (.031,1.44,.16),(.048,1.421,.162),(.065,1.34,.178)],nylon,.009,up=(0,0,1))
        self.pad(0,1.346,.257,.301,.104,.095,'39586a')
        self.pad(0,1.114,.29,.244,.175,.065,'314f61')
        self.pad(0,1.190,.324,.216,.008,.006,nylon)
        self.pad(-.07,1.169,.329,.008,.042,.006,metal)
        self.pad(0,1.115,.325,.086,.044,.005,leather)
        self.tube([(-.026,1.106,.33),(-.007,1.126,.33),(.007,1.110,.33),
            (.014,1.116,.33),(.026,1.106,.33)],'f6d69d',.0022)
        for s in (-1,1):
            self.pad(s*.083,1.311,.304,.024,.155,.009,nylon)
            self.pad(s*.083,1.274,.312,.035,.033,.012,metal)
            self.pad(s*.083,1.274,.321,.023,.017,.006,nylon)
            self.pad(s*.144,1.081,.21,.053,.147,.103,nylon)
            self.tube([(s*.145,1.,.278),(s*.149,1.19,.278),(s*.14,1.332,.268)],nylon,.004)
            strap=[(.093,1.36,.165),(.108,1.466,.092),(.129,1.499,.014),
                   (.135,1.473,-.092),(.139,1.413,-.136),(.141,1.318,-.163),
                   (.146,1.22,-.167),(.153,1.155,-.144),(.172,1.104,-.101),
                   (.191,1.09,.01),(.166,1.079,.103),(.127,1.05,.183)]
            self.tube([(x*s,y,z) for x,y,z in strap],nylon,.011,.026,up=(1,0,0),n=10)
            self.pad(s*.143,1.247,-.177,.043,.058,.013,'263849')
            self.pad(s*.143,1.249,-.185,.039,.007,.005,metal)
        self.shape(-.147,.205,[(1.117,.027,.027),(1.21,.027,.027),
            (1.23,.018,.018),(1.241,.018,.018)],'648a8a',1,12)
        self.pad(-.147,1.243,.205,.04,.024,.04,'273944')

    def glasses(self,eye,colour):
        self.joint=3
        x,y,z=abs(eye[0]),eye[1],eye[2]-.025
        for s in [-1,1]:
            path=[]
            for i in range(21):
                a=2*pi*i/20
                u=.0235*shape(cos(a),.76)
                v=.016*shape(sin(a),.76)
                path.append((s*(x+u),y+v,z+.16*u))
            self.tube(path,colour,.00165,up=(0,0,1))
            self.tube([(s*(x+.023),y+.006,z+.003),(s*.069,y+.006,z+.007),
                       (s*.081,y+.004,-.063),(s*.079,y+.001,-.022),
                       (s*.078,y-.016,.003)],colour,.002)
        self.tube([(-.01,y+.004,z-.004),(0,y+.008,z-.009),(.01,y+.004,z-.004)],colour,.0019)
        self.joint=0

    def watch(self,at):
        self.joint=-2
        x,y,z=at
        self.shape(x,z,[(y+.029,.037,.041),(y+.049,.037,.042)],'253037',1.,14)
        self.pad(x-.036,y+.039,z,.012,.033,.034,'aeaaa3')
        self.pad(x-.042,y+.039,z,.005,.026,.027,'132735')
        self.joint=0

    def carry(self):
        # Foldover shoulder bag with narrow strap across the chest.
        self.tube([(-.161,.918,.134),(-.032,1.21,.161),(.108,1.45,.10),(.124,1.48,.017),
                   (.126,1.433,-.112),(.076,1.345,-.165),(-.016,1.235,-.19),
                   (-.142,1.064,-.112),(-.181,.997,-.042),(-.204,.906,.057)],
                  '604636',.013,.005,up=(0,0,1))
        self.pad(-.14,.881,.153,.204,.226,.101,'6e4935')
        self.pad(-.14,.918,.207,.206,.101,.016,'916044')
        self.pad(-.14,.875,.218,.021,.027,.007,'c9ae71')

    def write(self,k,actor,folder):
        if k==0:
            self.pack()
        if k in (2,5,6):
            eye=actor.marks['l-eye'].copy()
            eye[1]-=actor.sole
            eye[2]-=.18
            self.glasses(eye*actor.scale*np.array([-1,1,-1]),'533320' if k==5 else '272b31')
        if k in (1,3,7):
            r,t=actor.transforms[3]
            pt=r@actor.marks['l-hand']+t
            self.watch((pt-np.array([0.,actor.sole,.18]))*actor.scale*np.array([-1,1,-1]))
        if k in (4,5):
            self.carry()
        if not self.vertices:
            return False
        np.array(self.vertices,dtype='<f4').tofile(folder/'kit.v')
        np.array(self.indices,dtype='<u4').tofile(folder/'kit.i')
        return True
