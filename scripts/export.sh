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
timeout 90 "$godot" --headless --path game --script res://tests/driving.gd 2>&1 | tee build/driving-test.log
grep -q 'EW DRIVE OK' build/driving-test.log
timeout 90 "$godot" --headless --path game --script res://flight_test.gd 2>&1 | tee build/flight-test.log
grep -q 'EW PLANE TEST OK' build/flight-test.log
timeout 90 "$godot" --headless --path game --script "$PWD/scripts/verify_vehicle_pack.gd" 2>&1 | tee build/vehicle-test.log
grep -q 'EW CAR TEST OK' build/vehicle-test.log
timeout 90 "$godot" --headless --path game --script "$PWD/scripts/verify_sky.gd" 2>&1 | tee build/sky-test.log
grep -q 'EW SKY TEST OK' build/sky-test.log
if grep -q 'ERROR:' build/{driving,flight,vehicle,sky}-test.log; then exit 1; fi
"$godot" --headless --path game --export-release Windows "$PWD/build/pc/EarthWalk.exe"
test -s build/pc/EarthWalk.pck
(cd build/pc && zip -q ../../site/EarthWalk-Windows.zip EarthWalk.exe EarthWalk.pck credits.txt)
"$godot" --headless --path game --export-release Web "$PWD/site/$prefix.html"
python scripts/web_shell.py "$prefix"
