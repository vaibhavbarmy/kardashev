"""Low-poly Earth for Compatibility / Intel Iris. Run via Blender -b -P."""

from __future__ import annotations

import sys
from pathlib import Path

import bpy


def _out_path() -> Path:
    args = sys.argv
    if "--out" in args:
        return Path(args[args.index("--out") + 1])
    return Path(__file__).resolve().parents[2] / "game/assets/generated/earth.glb"


def main() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3, radius=1.0)
    earth = bpy.context.active_object
    earth.name = "Earth"
    mat = bpy.data.materials.new("EarthMat")
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    bsdf = nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (0.18, 0.42, 0.62, 1.0)
        bsdf.inputs["Roughness"].default_value = 0.55
    earth.data.materials.append(mat)
    ring = bpy.data.curves.new("Terminator", "CURVE")
    ring.dimensions = "3D"
    spline = ring.splines.new("NURBS")
    spline.points.add(7)
    for i, point in enumerate(spline.points):
        angle = (i / 8.0) * 6.28318
        point.co = (1.08 * __import__("math").cos(angle), 1.08 * __import__("math").sin(angle), 0.0, 1.0)
    spline.use_cyclic_u = True
    ring_obj = bpy.data.objects.new("TerminatorRing", ring)
    bpy.context.collection.objects.link(ring_obj)
    out = _out_path()
    out.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=str(out), export_format="GLB")
    print("wrote", out)


if __name__ == "__main__":
    main()
