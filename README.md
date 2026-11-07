# Kardashev

Kid-safe Earth-steward game. Raise Sagan **K** from **0.73** to **1.0**. Force drops the ledger.

Godot **4.7.2** client (GDScript, Compatibility). Rust WebSocket authority on Fly.

## Run locally

```bash
python3 tools/validate_config.py
python3 tools/sync_config.py
/Applications/Godot.app/Contents/MacOS/Godot --path game
```

Headless check:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --path game --headless --script res://tests/HeadlessVerify.gd
```

Authority:

```bash
cd server
KARDASHEV_CONFIG=../config cargo test
KARDASHEV_CONFIG=../config cargo run -p kardashev-server
```

A kid can finish a solo run in the editor: gates → Earth hub → **Insolation Weave** (always unlocked) → field notes.

Web export (templates already installed for 4.7.2.stable):

```bash
python3 tools/sync_config.py
/Applications/Godot.app/Contents/MacOS/Godot --path game --headless --export-release Web export_output/web/index.html
python3 -m http.server 8088 --directory export_output/web
```

## Layout

```
config/     source of truth (copied into game/config for export)
game/       Godot 4.7.2
server/     axum + tokio WebSocket authority
docs/       gdd.md, export.md, sheepit.md
tools/      validate, sync, blender, export helpers
```

## Deploy

See `docs/export.md`. Short version:

```bash
brew install flyctl
fly auth login
fly apps create kardashev-civilisation
fly deploy
```

`wss://kardashev-civilisation.fly.dev/ws`

## Legal assets

`config/assets_manifest.json`. Fonts: Atkinson Hyperlegible + Sora (OFL). Optional Kenney CC0.

```bash
bash tools/export/download_legal_assets.sh
```
