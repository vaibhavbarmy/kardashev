"""Low-poly Kin Ark lander. Run via Blender -b -P."""

from __future__ import annotations

import sys
from pathlib import Path

import bpy


def _out_path() -> Path:
    args = sys.argv
    if "--out" in args:
        return Path(args[args.index("--out") + 1])
    return Path(__file__).resolve().parents[2] / "game/assets/generated/lander.glb"


def main() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=0.45, depth=0.7, location=(0.0, 0.0, 0.2))
    body = bpy.context.active_object
    body.name = "LanderBody"
    bpy.ops.mesh.primitive_cylinder_add(vertices=6, radius=0.12, depth=0.5, location=(0.28, 0.0, -0.25))
    leg_a = bpy.context.active_object
    leg_a.name = "LegA"
    bpy.ops.mesh.primitive_cylinder_add(vertices=6, radius=0.12, depth=0.5, location=(-0.28, 0.0, -0.25))
    leg_b = bpy.context.active_object
    leg_b.name = "LegB"
    gold = bpy.data.materials.new("SolarGold")
    gold.use_nodes = True
    bsdf = gold.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (0.96, 0.77, 0.26, 1.0)
    moon = bpy.data.materials.new("Moon")
    moon.use_nodes = True
    mbsdf = moon.node_tree.nodes.get("Principled BSDF")
    if mbsdf:
        mbsdf.inputs["Base Color"].default_value = (0.78, 0.76, 0.71, 1.0)
    body.data.materials.append(gold)
    leg_a.data.materials.append(moon)
    leg_b.data.materials.append(moon)
    out = _out_path()
    out.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=str(out), export_format="GLB")
    print("wrote", out)


if __name__ == "__main__":
    main()
