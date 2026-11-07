#!/usr/bin/env bash
set -euo pipefail
VER="4.7.2"
URL="https://github.com/godotengine/godot/releases/download/${VER}-stable/Godot_v${VER}-stable_export_templates.tpz"
DEST="$HOME/Library/Application Support/Godot/export_templates/${VER}.stable"
CACHE="${TMPDIR:-/tmp}/Godot_v${VER}-stable_export_templates.tpz"
mkdir -p "$(dirname "$DEST")"
if [[ ! -f "$CACHE" ]]; then
  echo "Downloading $URL"
  curl -L --fail --retry 3 -o "$CACHE" "$URL"
fi
rm -rf /tmp/godot-tpz-extract
mkdir -p /tmp/godot-tpz-extract
unzip -o "$CACHE" -d /tmp/godot-tpz-extract
mkdir -p "$DEST"
if [[ -d /tmp/godot-tpz-extract/templates ]]; then
  cp -R /tmp/godot-tpz-extract/templates/. "$DEST/"
else
  cp -R /tmp/godot-tpz-extract/. "$DEST/"
fi
echo "Installed templates to $DEST"
ls "$DEST" | head
