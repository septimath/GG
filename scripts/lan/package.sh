#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
d="$(mktemp -d)"
trap 'rm -rf "$d"' EXIT
base=https://nodejs.org/dist/v24.24.0
curl --fail --silent --show-error --location --retry 3 --max-time 180 "$base/win-x64/node.exe" -o "$d/node.exe"
(
 cd "$d"
 printf '%s  %s\n' '48d1892809ac34d21aed7b21b3fbf6d6a4273b34a6637215e02f2d8fcefcb38e' node.exe | sha256sum -c -
)
curl --fail --silent --show-error --location --retry 3 'https://raw.githubusercontent.com/nodejs/node/v24.24.0/LICENSE' -o "$d/Node-LICENSE.txt"
cp scripts/lan/{server.mjs,bridge.js,START-HERE.txt} "$d/"
cp scripts/lan/Start-EarthWalk-LAN.cmd "$d/Start-OTRADES-LAN.cmd"
out="$PWD/site/EarthWalk-LAN.zip"
rm -f "$out"
(cd "$d" && zip -q -9 "$out" node.exe server.mjs bridge.js Start-OTRADES-LAN.cmd START-HERE.txt Node-LICENSE.txt)
unzip -tq "$out"
cp scripts/lan/lan.html site/lan.html
