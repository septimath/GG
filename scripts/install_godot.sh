#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/godot
cd build/godot
url=https://github.com/godotengine/godot-builds/releases/download/4.8-stable
for archive in Godot_v4.8-stable_{linux.x86_64.zip,export_templates.tpz}; do
  if [[ ! -s "$archive" ]] || ! grep -F "  $archive" ../../scripts/godot.sha512 | sha512sum -c -; then
    curl -fSL --retry 3 --max-time 720 -o "$archive.tmp" "$url/$archive"
    mv "$archive.tmp" "$archive"
  fi
done
sha512sum -c ../../scripts/godot.sha512
unzip -oq Godot_v4.8-stable_linux.x86_64.zip
ln -sf Godot_v4.8-stable_linux.x86_64 godot
dest="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/4.8.stable"
mkdir -p "$dest"
unzip -ojq Godot_v4.8-stable_export_templates.tpz 'templates/web*zip' 'templates/windows_release_x86_64*' -d "$dest"
./godot --version
