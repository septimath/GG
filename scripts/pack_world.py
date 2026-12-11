"""Package a local vector/DEM tile set. Never send map requests from the game."""
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone
import gzip, json, math, sqlite3, urllib.request, time

WORLD=Path("site/world")
BBOX=(37.37,55.69,37.90,56.06)
PLAY=(37.48,55.77,37.79,55.98)
def xy(lon,lat,z):
    n=2**z
    return math.floor((lon+180)/360*n), math.floor((1-math.asinh(math.tan(math.radians(lat)))/math.pi)/2*n)
def cells(z,bounds):
    w,s,e,n=bounds
    x0,y0=xy(w,n,z);x1,y1=xy(e,s,z)
    for y in range(y0,y1+1):
        for x in range(x0,x1+1):
            yield x,y
def put(path, data):
    path.parent.mkdir(parents=True,exist_ok=True)
    path.write_bytes(data)
def fetch(url):
    for i in range(4):
        try:
            req=urllib.request.Request(url,headers={"User-Agent":"EarthWalk regional data builder/1.0"})
            with urllib.request.urlopen(req,timeout=60) as resp:
                return resp.read()
        except Exception:
            if i==3: raise
            time.sleep(2**i)
def vector():
    count=0
    db=sqlite3.connect("build/moscow.mbtiles")
    for z in range(11,15):
        for x,y in cells(z,BBOX):
            row=db.execute("SELECT tile_data FROM tiles WHERE zoom_level=? AND tile_column=? AND tile_row=?", (z,x,(1<<z)-1-y)).fetchone()
            if row is None: continue
            data=bytes(row[0])
            if data[:2]==b"\x1f\x8b": data=gzip.decompress(data)
            if not data: continue
            put(WORLD/f"vector/{z}/{x}/{y}.pbf",data)
            count+=1
    db.close()
    # Fail loudly if the dataset cannot cover the intended spawn.
    x,y=xy(37.595357,55.857993,14)
    if not (WORLD/f"vector/14/{x}/{y}.pbf").is_file() or count<100:
        raise RuntimeError(f"Regional vector package incomplete: {count} tiles")
    return count
def dem_one(item):
    z,x,y=item
    path=WORLD/f"dem/{z}/{x}/{y}.png"
    if path.exists() and path.read_bytes()[:8]==b"\x89PNG\r\n\x1a\n": return 1
    data=fetch(f"https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{x}/{y}.png")
    if data[:8]!=b"\x89PNG\r\n\x1a\n": raise RuntimeError(f"Not a PNG: {z}/{x}/{y}")
    put(path,data)
    return 1
def main():
    v=vector()
    items=[(z,x,y) for z in (12,13) for x,y in cells(z,BBOX)]
    with ThreadPoolExecutor(max_workers=4) as pool:
        d=sum(pool.map(dem_one,items))
    assets_file=Path("site/material-manifest.json")
    assets=json.loads(assets_file.read_text()) if assets_file.is_file() else {}
    manifest={"assets":assets,"schema":1,"builtAt":datetime.now(timezone.utc).isoformat(),"vectorTiles":v,"demTiles":d,"bounds":PLAY,"buffer":BBOX,"source":"OpenStreetMap via BBBike, processed with Planetiler/OpenMapTiles; Mapzen Terrain Tiles (AWS)"}
    put(WORLD/"manifest.json",json.dumps(manifest,ensure_ascii=False,indent=2).encode())
    print(json.dumps(manifest,ensure_ascii=False))
if __name__=="__main__": main()
