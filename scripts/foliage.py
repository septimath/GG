"""Small original, tileable noise field and cutout canopy baked once per build."""
import math, random
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import map_coordinates

def bake(out):
    y,x=np.mgrid[:512,:512]/512
    field=np.zeros_like(x)
    rng=np.random.default_rng(703)
    for power in range(2,9):
        size=2**power
        field+=map_coordinates(rng.normal(size=(size,size)),[y*size,x*size],mode='grid-wrap')*.64**power
    cloud=np.clip(128+field*89,0,255).astype('uint8')
    Image.fromarray(cloud).convert('RGB').save(out/'cloud.bin',format='JPEG',quality=93)

    leaf=Image.new('RGB',(512,512))
    draw=ImageDraw.Draw(leaf)
    rnd=random.Random(149)
    for i in range(200):
        a=rnd.random()*math.tau
        r=199*math.sqrt(rnd.random())
        cx,cy=256+r*math.cos(a),256+r*math.sin(a)
        shade=rnd.randint(85,164)+int((256-cy)*.14)
        draw.line((256,268,cx,cy),(48,154,35),2)
        for j in range(69):
            theta=rnd.random()*math.tau
            d=math.sqrt(rnd.random())*rnd.uniform(27,57)
            u=cx+math.cos(theta)*d
            v=cy+math.sin(theta)*d
            value=shade+rnd.randrange(-39,48)
            # Offset sprays break up the previous solid, circular outline.
            w, h = rnd.uniform(2.6, 5.3), rnd.uniform(1.5, 3.6)
            draw.ellipse((u-w,v-h,u+w,v+h),(value,248,value))
            draw.line((u, v, u+math.cos(theta)*6.5, v+math.sin(theta)*6.5),
                      (value+21, 233, value), 2)
    leaf.save(out/'crown.bin',format='JPEG',quality=93,subsampling=0)
