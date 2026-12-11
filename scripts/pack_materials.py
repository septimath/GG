"""Download optional CC0 PBR materials once, during build. Failed assets retain procedural fallback."""
from pathlib import Path
import json, urllib.request, time
ROOT=Path('site')
ASSETS={'grass':('leafy_grass',('diff','nor_gl','rough')), 'asphalt':('asphalt_floor',('diff','nor_gl','rough')), 'concrete':('dirty_concrete',('diff','nor_gl','rough'))}
def get(url):
    req=urllib.request.Request(url,headers={'User-Agent':'EarthWalk-Moscow asset pack/1.0'})
    with urllib.request.urlopen(req,timeout=40) as response:
        return response.read()
def main():
    result={}
    for name,(slug,maps) in ASSETS.items():
        try:
            info=json.loads(get('https://api.polyhaven.com/files/'+slug))
        except Exception as exc:
            print('Optional material',slug,exc);continue
        for channel in maps:
            try:
                path=f'assets/{name}_{channel}.jpg'
                target=ROOT/path
                if not target.is_file():
                    keys={'diff':('Diffuse','diff','Color','col'),'rough':('Rough','rough','Roughness'),'nor_gl':('nor_gl',)}[channel]
                    entry=next((info[key]['1k']['jpg'] for key in keys if key in info and 'jpg' in info[key].get('1k',{})),None)
                    if entry is None: raise ValueError('No compatible 1K JPEG')
                    url=entry['url']
                    if not url.startswith('https://dl.polyhaven.org/'):
                        raise ValueError('Unexpected download host')
                    data=get(url)
                    if not data.startswith(b'\xff\xd8'):raise ValueError('Not JPEG')
                    target.parent.mkdir(parents=True,exist_ok=True)
                    target.write_bytes(data)
                result[name+'_'+channel]=path
            except Exception as exc:
                print('Optional map',slug,channel,exc)
        time.sleep(0.3)
    (ROOT/'material-manifest.json').write_text(json.dumps(result,indent=2))
if __name__=='__main__':main()
