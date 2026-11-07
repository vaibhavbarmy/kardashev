#!/usr/bin/env bash
# OFL fonts + optional Kenney CC0. No itch scrapes.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
FONT="$ROOT/game/assets/fonts"
KENNEY="$ROOT/game/assets/kenney"
mkdir -p "$FONT" "$KENNEY"

curl -fsSL "https://raw.githubusercontent.com/googlefonts/atkinson-hyperlegible/main/fonts/ttf/AtkinsonHyperlegible-Regular.ttf" -o "$FONT/AtkinsonHyperlegible-Regular.ttf"
curl -fsSL "https://raw.githubusercontent.com/googlefonts/atkinson-hyperlegible/main/fonts/ttf/AtkinsonHyperlegible-Bold.ttf" -o "$FONT/AtkinsonHyperlegible-Bold.ttf"
curl -fsSL "https://raw.githubusercontent.com/googlefonts/atkinson-hyperlegible/main/fonts/ttf/AtkinsonHyperlegible-Italic.ttf" -o "$FONT/AtkinsonHyperlegible-Italic.ttf"
curl -fsSL "https://raw.githubusercontent.com/googlefonts/atkinson-hyperlegible/main/fonts/ttf/AtkinsonHyperlegible-BoldItalic.ttf" -o "$FONT/AtkinsonHyperlegible-BoldItalic.ttf"
curl -fsSL "https://raw.githubusercontent.com/googlefonts/atkinson-hyperlegible/main/OFL.txt" -o "$FONT/OFL-Atkinson.txt"

# Sora (OFL) from the official repo
curl -fsSL "https://github.com/sora-xor/sora-font/raw/master/fonts/ttf/Sora-Regular.ttf" -o "$FONT/Sora-Regular.ttf" || true
curl -fsSL "https://github.com/sora-xor/sora-font/raw/master/fonts/ttf/Sora-SemiBold.ttf" -o "$FONT/Sora-SemiBold.ttf" || true
curl -fsSL "https://github.com/sora-xor/sora-font/raw/master/fonts/ttf/Sora-Bold.ttf" -o "$FONT/Sora-Bold.ttf" || true
curl -fsSL "https://raw.githubusercontent.com/sora-xor/sora-font/master/OFL.txt" -o "$FONT/OFL-Sora.txt" || true

echo "Fonts attempted in $FONT"
ls -la "$FONT"
