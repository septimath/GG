# EarthWalk actors

The eight small EWP2 files in `game/art/cast` are the runtime assets. Godot reads them directly on Windows and Web. Normal builds and the running client do not download character data or need the tools below.

## Offline rebuild

Tested with CPython 3.12, NumPy 2.3.5, SciPy 1.17.0 and Node 24.21. From the repository root with Bash and a Python virtual environment:

```bash
set -eu
src="$PWD/build/human"
mkdir -p "$src"
base=https://raw.githubusercontent.com/makehumancommunity/mpfb2/0bf1118c5918b60c6f86c7ad7f05fa3cf1012613/src/mpfb/data
curl -fsSL "$base/3dobjs/base.obj" -o "$src/base.obj"
curl -fsSL "$base/rigs/standard/weights.game_engine.json" -o "$src/weights.json"
for file in {caucasian,asian,african}-{female,male}-young caucasian-{female,male}-old; do
  curl -fsSL "$base/targets/macrodetails/$file.target.gz" -o "$src/$file.target.gz"
done
curl -fsSL https://files.makehumancommunity.org/asset_packs/makehuman_system_assets/makehuman_system_assets_cc0.zip -o "$src/system.zip"
python -m pip install numpy==2.3.5 scipy==1.17.0
npm install --prefix "$src" --save-exact meshoptimizer@1.3.0 sharp@0.35.6
python scripts/people/bake.py "$src"
```

Append a list of cast IDs to rebuild a subset. The source pack's SHA-256 is checked by the baker. The MPFB2 revision pins the geometry, shape targets and rig weights. For asset licenses see [ASSETS.md](../../ASSETS.md). The CC0 data is used without including the MakeHuman application.

1. Fit each outfit to an adult shape blend, transfer weights, strip hidden faces and retarget limbs to the rest pose. Add original accessories. Use the actual shoe soles as ground level.
2. Bake vertex occlusion against the clothed character. Pack one 1024px WebP atlas per outfit, including a second, denser UV island for the face. Store the material number in the whole portion of U.
3. Reduce each part independently with meshoptimizer. Build three index buffers sharing vertices and one material. Preserve skinning, texture seams and normals in the reduction metric.
4. Load once per variant. In the spatial shader, rotate limbs, blend shoulders and waist, animate the eyelids, shift weight, and solve the hip and knee angles from the foot trajectory.

EWP2 consists of ASCII magic, two little-endian uint32 lengths (WebP bytes and inflated geometry bytes), the WebP and a zlib stream. The stream has four uint32 counts for vertices, full, medium and distant indices. It stores float32 XYZ, normals, UV, UV2 (rig), RGBA (weights, blink, dye, occlusion or accessory colour) arrays followed by three uint32 index arrays. `scripts/verify_people.gd` exercises every variant and the resource sharing path.
