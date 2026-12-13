#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build site/vendor site/world
cp index.html site/
touch site/.nojekyll
# Pin the runtime; no CDN dependency during gameplay.
npm install --prefix build --no-audit --no-fund --save-exact three@0.160.1 maplibre-gl@5.6.1 @mapbox/vector-tile@1.3.1 pbf@3.2.1 esbuild@0.25.12
cp build/node_modules/three/build/three.module.js site/vendor/
cp build/node_modules/maplibre-gl/dist/maplibre-gl.{js,css} site/vendor/
printf 'export {VectorTile} from "@mapbox/vector-tile";\n' > build/vector-entry.mjs
printf 'export {default} from "pbf";\n' > build/pbf-entry.mjs
build/node_modules/.bin/esbuild build/vector-entry.mjs --bundle --format=esm --minify --outfile=site/vendor/vector-tile.mjs
build/node_modules/.bin/esbuild build/pbf-entry.mjs --bundle --format=esm --minify --outfile=site/vendor/pbf.mjs
# Preserve upstream license texts, including transitive dependencies.
python - <<'PY'
from pathlib import Path
import shutil
dest=Path('site/vendor/licenses')
for p in Path('build/node_modules').rglob('*'):
    if p.is_file() and p.name.lower().startswith(('license','copying','notice')):
        target=dest/p.relative_to('build/node_modules')
        target.parent.mkdir(parents=True,exist_ok=True)
        shutil.copyfile(p,target)
PY
# The full Moscow extract is downloaded once; only the buffered regional tiles are shipped.
test -s build/Moscow.osm.pbf || curl -fL --retry 3 --max-time 1200 -o build/Moscow.osm.pbf.tmp https://download.bbbike.org/osm/bbbike/Moscow/Moscow.osm.pbf
if test -s build/Moscow.osm.pbf.tmp; then mv build/Moscow.osm.pbf.tmp build/Moscow.osm.pbf; fi
test -s build/planetiler.jar || curl -fL --retry 3 --max-time 600 -o build/planetiler.jar.tmp https://github.com/onthegomap/planetiler/releases/download/v0.9.1/planetiler.jar
if test -s build/planetiler.jar.tmp; then mv build/planetiler.jar.tmp build/planetiler.jar; fi
if ! test -s build/moscow.mbtiles; then
  java -Xmx5g -jar build/planetiler.jar --download --area=moscow --osm-path=build/Moscow.osm.pbf --output=build/moscow.mbtiles --bounds=37.37,55.69,37.90,56.06 --minzoom=11 --maxzoom=14 --threads=4 --force
fi
python scripts/pack_materials.py
python scripts/pack_world.py
python -m pip install --quiet --disable-pip-version-check osmium==4.4.0
python scripts/pack_svao.py
python scripts/check_site.py
python scripts/pack_single.py
