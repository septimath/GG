#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
godot="${GODOT:-$PWD/build/godot/godot}"
prefix="ew-${GITHUB_SHA:-local}"
mkdir -p build/pc
cp index.html site/classic.html
cat ASSETS.md > site/credits.txt
for license in LICENSE.txt COPYRIGHT.txt; do
  curl -fsSL --retry 3 "https://raw.githubusercontent.com/godotengine/godot/4.8-stable/$license" >> site/credits.txt
done
cp site/credits.txt build/pc/
"$godot" --headless --path game --import
timeout 120 "$godot" --headless --path game --script res://test.gd 2>&1 | tee build/test.log
grep -q 'EW TEST OK' build/test.log
if grep -q 'ERROR:' build/test.log; then exit 1; fi
"$godot" --headless --path game --export-release Windows "$PWD/build/pc/EarthWalk.exe"
test -s build/pc/EarthWalk.pck
(cd build/pc && zip -q ../../site/EarthWalk-Windows.zip EarthWalk.exe EarthWalk.pck credits.txt)
"$godot" --headless --path game --export-release Web "$PWD/site/$prefix.html"
python scripts/web_shell.py "$prefix"
