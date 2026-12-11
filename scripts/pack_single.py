"""Produce a self-contained offline HTML with local engine, map data and textures."""
import base64, gzip, json, pathlib
root=pathlib.Path('site')
paths=[p for directory in ('vendor','world','assets') if (root/directory).exists() for p in (root/directory).rglob('*') if p.is_file()]
pack={}
for path in sorted(paths):
    name=path.relative_to(root).as_posix()
    if name.startswith('vendor/licenses/'): continue
    raw=path.read_bytes()
    compressed=gzip.compress(raw,compresslevel=6,mtime=0)
    zipped=len(compressed)+64<len(raw)
    pack[name]=[int(zipped),base64.b64encode(compressed if zipped else raw).decode('ascii')]
licenses=[]
for p in (root/'vendor/licenses').rglob('*'):
    if p.is_file():
        licenses.append(p.relative_to(root).as_posix()+'\n'+p.read_text(errors='replace'))
pack['licenses.txt']=[1,base64.b64encode(gzip.compress('\n\n'.join(licenses).encode(),mtime=0)).decode('ascii')]
source=(root/'index.html').read_text()
tag='<script>window.EW_PACK='+json.dumps(pack,separators=(',',':'))+';<\/script>'
# The slash above is only a Python string escape; ensure actual closing HTML tag.
tag=tag.replace('<\\/script>','</script>')
assert '<script type="module">' in source
out=source.replace('<script type="module">',tag+'\n<script type="module">',1)
target=root/'EarthWalk-SVAO.html'
target.write_text(out,encoding='utf-8')
print(f'Standalone HTML: {target.stat().st_size/1048576:.1f} MiB; {len(pack)} embedded resources')
