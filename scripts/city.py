"""Compile OpenMapTiles + Terrarium into indexed, independently zipped city cells."""
import json, math, zlib, collections, random
from pathlib import Path
import mapbox_vector_tile, mapbox_earcut
import numpy as np
from PIL import Image, ImageDraw, ImageColor
from scipy.ndimage import map_coordinates
from shapely.geometry import box, shape
import shapely
from shapely import affinity
from atlas_tiles import AtlasTiles

SRC = Path('site/world')
OUT = Path('game/data')
OUT.mkdir(exist_ok=True)
LON, LAT = 37.62, 55.87
S = 40075016.686 * math.cos(math.radians(LAT))
CELL = 256
W, H = 16384, 21504
rng = random.Random(1252558)

def merc(lon, lat):
    return (lon + 180) / 360, (1 - math.asinh(math.tan(math.radians(lat))) / math.pi) / 2

X, Y = merc(LON, LAT)
def project(lon, lat):
    u,v = merc(lon,lat)
    return round((u-X)*S, 1), round((v-Y)*S, 1)

def pieces(g, kind):
    if g.is_empty:
        return
    if g.geom_type == kind:
        yield g
    elif hasattr(g, 'geoms'):
        for item in g.geoms:
            yield from pieces(item, kind)

def pixels(points):
    return [(round((x+W/2)/4), round((y+H/2)/4)) for x,y in points]

def heights():
    # Pixel centers, bilinear resampling; 3x3 low-pass at 36 m before 16 m grid.
    n = 8192*256
    x = (X+np.arange(-W//2,W//2+1,16)/S)*n-.5
    y = (Y+np.arange(-H//2,H//2+1,16)/S)*n-.5
    ox,oy = int(x.min()-12)//256,int(y.min()-12)//256
    rows = []
    for j in range(oy,int(y.max()+12)//256+1):
        rows.append(np.hstack([np.asarray(Image.open(SRC/f'dem/13/{i}/{j}.png').convert('RGB'))
                               for i in range(ox,int(x.max()+12)//256+1)]))
    r,g,b = np.vstack(rows).astype('f').transpose(2,0,1)
    dem = r*256+g+b/256-32768
    yy,xx = np.meshgrid(y-oy*256,x-ox*256,indexing='ij')
    avg = sum(map_coordinates(dem,[yy+j*36*n/S,xx+i*36*n/S],order=1)*(2-abs(i))*(2-abs(j))
              for i in (-1,0,1) for j in (-1,0,1))/16
    assert 50 < avg.min() < avg.max() < 350, (avg.min(),avg.max())
    (OUT/'dem.bin').write_bytes(np.rint(avg*100).astype('<i2').tobytes())

def vegetation_filter():
    """Check exact distances including lanes across cell seams, after raster scatter."""
    records=np.array([r for chunk in chunks.values() for r in chunk[1]])
    lines=shapely.linestrings(records[:,:4].reshape((-1,2,2)))
    widths=records[:,4]
    # Half carriageway + modeled sidewalk + room for a trunk and nearby shrub.
    clearance=widths*.5+np.where(widths>=6,1.65,0)+1.15
    roads=shapely.STRtree(lines)
    generated=np.array([row[:2] for c in chunks.values() for row in c[2] if row[2]<0])
    keep=np.ones(len(generated),dtype=bool)
    for offset in range(0,len(generated),20000):
        points=shapely.points(generated[offset:offset+20000])
        ti,ri=roads.query(points,predicate="dwithin",distance=clearance.max())
        conflict=shapely.distance(points[ti],lines[ri])<clearance[ri]
        keep[ti[conflict]+offset]=False
    accepted=iter(keep)
    for c in chunks.values():
        c[2]=[row for row in c[2] if row[2]>=0 or next(accepted)]
    assert next(accepted,None) is None
    print('Procedural trees excluded from roads:',len(keep)-int(keep.sum()))

def cell(x,y):
    return chunks[int(x//CELL),int(y//CELL)]

def road(g, width):
    line = list(g.coords)
    draw.line(pixels(line), fill=5 if width>=8 else 4, width=max(1,round(width/4)))
    mask.line(pixels(line), fill=0, width=max(1,math.ceil((width+3)/4)))
    for a,b in zip(line,line[1:]):
        n = math.ceil(math.dist(a,b)/65)
        for i in range(n):
            x,y = [round(q+(p-q)*i/n,1) for q,p in zip(a,b)]
            u,v = [round(q+(p-q)*(i+1)/n,1) for q,p in zip(a,b)]
            if math.hypot(x-u,y-v)>.35:
                cell((x+u)/2,(y+v)/2)[1].append([x,y,u,v,width])

def footprint(g, tags, water):
    if g.area < 3: return
    g = g.simplify(.45)
    rings = [list(r.coords)[:-1] for r in [g.exterior,*g.interiors]]
    draw.polygon(pixels(rings[0]), fill=2 if water else 3)
    mask.polygon(pixels(rings[0]),fill=0)
    pts = np.asarray(sum(rings,[])).round(1)
    idx = mapbox_earcut.triangulate_float64(pts,np.cumsum(list(map(len,rings)),dtype='uint32'))
    if not len(idx): return
    h = min(550,max(2,float(tags.get('render_height') or 7)))
    base = min(h-1,max(0,float(tags.get('render_min_height') or 0)))
    color = ''
    try:
        color = '%02x%02x%02x' % ImageColor.getrgb(tags.get('colour','').split(';')[0])[:3]
    except ValueError: pass
    x,y = g.centroid.coords[0]
    cell(x,y)[0].append([0 if water else h,base,color,list(map(len,rings)),pts.flatten().tolist(),idx.tolist()])

# Keep point features separate from name labels. Placement and orientation of the
# models are illustrative. Snap transit furniture to the outside of the nearest lane.
fixtures = set()
def place_fixtures():
    roads=np.array([r for c in chunks.values() for r in c[1] if r[4]>=6])
    lines=shapely.linestrings(roads[:,:4].reshape((-1,2,2)))
    nearby=shapely.STRtree(lines)
    for x,y,kind,name in sorted(fixtures):
        yaw=0.
        if kind in ('bus_stop','subway_entrance'):
            pt=shapely.Point(x,y)
            i=nearby.nearest(pt)
            a,b,u,v,width=roads[i]
            angle=math.atan2(v-b,u-a)
            nx,ny=-math.sin(angle),math.cos(angle)
            d=nx*(x-a)+ny*(y-b)
            side=1 if d>=0 else -1
            yaw=-angle+(math.pi if side>0 else 0)
            margin=max(0,width/2+1.65-abs(d)) if pt.distance(lines[i])<14 else 0
            x+=nx*side*margin
            y+=ny*side*margin
        cell(x,y)[4].append([round(x,1),round(y,1),kind,round(yaw,4),name])
        if kind not in ('bus_stop','subway_entrance'):
            mask.ellipse(pixels([(x-6,y-6),(x+6,y+6)]),fill=0)
    print(collections.Counter(f[2] for f in fixtures))

def tile(p):
    i,j = int(p.parent.name),int(p.stem)
    x,y = (i/16384-X)*S,(j/16384-Y)*S
    size = S/16384
    if not district.intersects(box(x-650,y-650,x+size+650,y+size+650)): return
    layers = mapbox_vector_tile.decode(p.read_bytes(), default_options={'y_coord_down':True})
    atlas_tiles.add(layers, x, y, size, WIDTHS)
    for key in ['landcover','water','building','transportation','poi']:
        if key not in layers: continue
        layer=layers[key]
        extent=layer['extent']
        bounds=box(0,0,extent,extent)
        k=size/extent
        for f in layer['features']:
            tags=f['properties']
            c=tags.get('class')
            fixture=tags.get('subclass') if key=='poi' else None
            if fixture not in ('bus_stop','subway_entrance','playground','table_tennis','skateboard','basketball','soccer'): fixture=None
            if key=='poi' and not fixture and (not tags.get('name') or c not in ('shop','pharmacy','cafe','restaurant','supermarket','bus_station','railway','hospital','school','bank','fast_food')): continue
            if key=='transportation' and (tags.get('brunnel')=='tunnel' or c not in WIDTHS): continue
            g=shape(f['geometry'])
            if not g.is_valid: g=g.buffer(0)
            g=affinity.affine_transform(g.intersection(bounds),[k,0,0,k,x,y])
            if key=='poi':
                for pt in pieces(g,'Point'):
                    if fixture:
                        fixtures.add((round(pt.x,1),round(pt.y,1),fixture,tags.get('name','')[:30]))
                        continue
                    cell(pt.x,pt.y)[3].append([round(pt.x,1),round(pt.y,1),tags['name'][:36]])
            elif key=='transportation':
                for line in pieces(g,'LineString'): road(line,WIDTHS[c])
            else:
                for poly in pieces(g,'Polygon'):
                    if key=='landcover':
                        path=pixels(poly.exterior.coords)
                        draw.polygon(path,fill=1)
                        mask.polygon(path,fill=3 if c=='wood' else 2)
                    else: footprint(poly,tags,key=='water')
    trees=SRC/f'trees/{i}/{j}.json'
    if trees.exists():
        for lon,lat,h in json.loads(trees.read_text()):
            a,b=project(lon,lat)
            cell(a,b)[2].append([a,b,h])
            mask.ellipse([v+d for d in (-1,1) for v in pixels([(a,b)])[0]],fill=0)

WIDTHS=dict(motorway=13,trunk=12,primary=11,secondary=9,tertiary=8,minor=6,service=4,path=1.9,track=2.4,living_street=5,pedestrian=4)
poly=shape(json.loads((SRC/'svao.geojson').read_text())['geometry'])
rings=[[[project(*p) for p in ring.coords] for ring in [part.exterior,*part.interiors]] for part in pieces(poly,'Polygon')]
from shapely.geometry import Polygon
from shapely.ops import unary_union
district=unary_union([Polygon(r[0],r[1:]) for r in rings])
chunks=collections.defaultdict(lambda:[[],[],[],[],[]])
raster=Image.new('L',(W//4,H//4),0)
draw=ImageDraw.Draw(raster)
scatter=Image.new('L',raster.size,1)
mask=ImageDraw.Draw(scatter)
heights()
from foliage import bake
bake(OUT)
atlas_tiles=AtlasTiles(OUT)
for p in sorted((SRC/'vector/14').glob('*/*.pbf')): tile(p)
atlas_tiles.finish()
place_fixtures()
mapped=sum(len(c[2]) for c in chunks.values())
# Additional vegetation is deterministic scenery, not a tree survey.
for i in range(-32,32):
    for j in range(-42,42):
        if not district.intersects(box(i*256-600,j*256-600,i*256+856,j*256+856)): continue
        for _ in range(315):
            x,y=i*256+rng.randrange(256),j*256+rng.randrange(256)
            kind=scatter.getpixel(pixels([(x,y)])[0])
            if rng.random() < (0,.22,.43,.98)[kind]:
                chunks[i,j][2].append([x,y,-rng.randint(4,17)])
vegetation_filter()
from district_layers import boundary, in_view, bake as bake_district
from plant_clearance import exclude_conflicts
area = boundary(project)
nearby = {k: c for k, c in chunks.items() if in_view(area.bounds, k)}
removed, scatter_removed = exclude_conflicts(nearby, area)
print("Otradnoye trees excluded from geometry:", removed, "mapped,", scatter_removed, "procedural")
mapped -= removed
index={}
with (OUT/'city.bin').open('wb') as out:
    for (i,j),data in sorted(chunks.items()):
        if not district.intersects(box(i*256-650,j*256-650,i*256+906,j*256+906)): continue
        raw=json.dumps(data,separators=(',',':'),ensure_ascii=False).encode()
        packed=zlib.compress(raw)
        index[f'{i},{j}']=[out.tell(),len(packed),len(raw)]
        out.write(packed)
assert len(index)>1500 and mapped>0
layers=bake_district(OUT,chunks,project)
(OUT/'index.json').write_text(json.dumps(dict(cells=index,rings=rings,scale=S,district=layers),separators=(',',':')))
palette=['dce5df','9fcaaa','70b7cb','b0bcb7','f8faf6','fffdf5']
raster.putpalette(bytes.fromhex(''.join(palette)))
raster.convert('RGB').resize((2048,2688),Image.Resampling.LANCZOS).save(OUT/'atlas.bin',format='JPEG',quality=90)
for name in ['grass','asphalt','concrete']:
    for suffix in ['diff','nor_gl','rough']:
        p=Path(f'site/assets/{name}_{suffix}.jpg')
        dest=OUT/(p.stem+'.bin')
        if p.exists(): Image.open(p).convert('RGB').resize((512,512)).save(dest,format='JPEG',quality=90)
        else: dest.unlink(missing_ok=True)
print(len(index),'cells;',mapped,'mapped trees;',sum(len(c[0]) for c in chunks.values()),'polygons')
