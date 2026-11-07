# SheepIt + Blender pipeline

Local machine: Intel Mac, Iris Plus. **Do not** path-trace hero frames on the laptop. Bake low-poly here; send heavy frames to SheepIt.

## Local Blender

Binary: `/Applications/Blender.app/Contents/MacOS/Blender` (4.5.14 LTS).

Scripts in `tools/blender/`:

```bash
/Applications/Blender.app/Contents/MacOS/Blender -b -P tools/blender/earth_lowpoly.py -- --out game/assets/generated/earth.glb
/Applications/Blender.app/Contents/MacOS/Blender -b -P tools/blender/lander_lowpoly.py -- --out game/assets/generated/lander.glb
```

Outputs are low-poly, hard-edged, Compatibility-friendly glTF. The playable v1 hub uses the 2D terminator shader; these meshes are for a later 3D hero pass and cinematic stills.

## SheepIt (account required — blocked on you)

1. Create an account at [sheepit-renderfarm.com](https://www.sheepit-renderfarm.com/).
2. Pack a `.blend` with packed textures, **Cycles**, frame range small (1–8 for stills, short for a dawn-ring turntable).
3. Keep samples modest (64–128) and resolution ≤ 1920 on first jobs.
4. Upload via the SheepIt client or web form. Download EXR/PNG when the job finishes.
5. Drop stills into `game/assets/generated/cinematics/` and add a row to `config/assets_manifest.json` (your own render, CC0 by this project).

Do **not** upload copyrighted meshes. Kenney/CC0 and the scripts in `tools/blender/` are the legal source.

## What v1 already ships without SheepIt

- Procedural starfield + Earth terminator shader
- Vector lander in Kin Ark
- Optional Kenney CC0 sprites if you run `tools/export/download_legal_assets.sh`

SheepIt makes the marketing stills and a future 3D Earth prettier. It is not required to finish a solo hub + station run.
