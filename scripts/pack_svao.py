"""Extract the administrative polygon and actual mapped tree nodes from the downloaded OSM snapshot."""
import collections, json, math, pathlib, re, urllib.request
import osmium
ROOT=pathlib.Path('site/world')
REL=1252558
class Extract(osmium.SimpleHandler):
    def __init__(self):
        super().__init__()
        self.geometry=None
        self.tiles=collections.defaultdict(list)
        self.factory=osmium.geom.GeoJSONFactory()
    def node(self,n):
        if n.tags.get('natural')!='tree' or not n.location.valid(): return
        lon,lat=n.location.lon,n.location.lat
        if not (37.37<=lon<=37.90 and 55.69<=lat<=56.06): return
        raw=n.tags.get('height','')
        m=re.match(r'^(\d+(?:[.,]\d+)?)\s*(?:m)?$',raw.strip())
        h=max(2,min(30,float(m.group(1).replace(',','.')))) if m else 6+(n.id%7)
        x=int((lon+180)/360*16384)
        y=int((1-math.asinh(math.tan(math.radians(lat)))/math.pi)/2*16384)
        self.tiles[x,y].append([round(lon,7),round(lat,7),round(h,1)])
    def area(self,a):
        if not a.from_way() and a.orig_id()==REL:
            try: self.geometry=json.loads(self.factory.create_multipolygon(a))
            except RuntimeError: pass
def save(path,data):
    path.parent.mkdir(parents=True,exist_ok=True)
    path.write_text(json.dumps(data,ensure_ascii=False,separators=(',',':')),encoding='utf-8')
def main():
    ex=Extract()
    ex.apply_file('build/Moscow.osm.pbf',locations=True,idx='flex_mem')
    geo=ex.geometry
    if geo is None:
        url='https://nominatim.openstreetmap.org/lookup?osm_ids=R1252558&format=geojson&polygon_geojson=1'
        req=urllib.request.Request(url,headers={'User-Agent':'EarthWalk regional world packer/1.0 (https://github.com/septimath/GG)'})
        with urllib.request.urlopen(req,timeout=60) as r: data=json.load(r)
        geo=data['features'][0]['geometry']
    if geo.get('type') not in ('Polygon','MultiPolygon') or not geo.get('coordinates'):
        raise RuntimeError('SVAO relation has no valid polygon')
    save(ROOT/'svao.geojson',{'type':'Feature','properties':{'name':'Северо-Восточный административный округ','osm_relation':REL,'source':'OpenStreetMap / ODbL'},'geometry':geo})
    for (x,y),rows in ex.tiles.items():
        save(ROOT/'trees'/str(x)/(str(y)+'.json'),rows)
    print('SVAO boundary saved; mapped trees:',sum(map(len,ex.tiles.values())))
if __name__=='__main__': main()
