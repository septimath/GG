from pathlib import Path
import json,re,subprocess,tempfile
root=Path("site")
manifest=json.loads((root/"world/manifest.json").read_text())
assert manifest["vectorTiles"]>=100
assert manifest["demTiles"]>=10
for name in ("three.module.js","maplibre-gl.js","maplibre-gl.css","vector-tile.mjs","pbf.mjs"):
    assert (root/"vendor"/name).stat().st_size>0,name
source=(root/"index.html").read_text()
script=re.search(r'<script type="module">(.*?)</script>',source,re.S)
assert script,"Engine module not found"
with tempfile.TemporaryDirectory() as tmp:
    path=Path(tmp)/"engine.mjs"
    path.write_text(script.group(1))
    subprocess.run(["node","--check",str(path)],check=True)
print("Static checks passed: JS syntax, local runtime and regional data.")
