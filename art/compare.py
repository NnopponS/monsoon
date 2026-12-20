"""Blender check: same lens, lighting and original bounds on both sides of each pair."""
import sys
from pathlib import Path

import bpy
from mathutils import Vector


ART = Path(__file__).resolve().parent
OUT = ART / "comparisons"
SHOTS = {
    "mali": ("people", (-0.28, 1, 0.06)),
    "boat_hauler": ("spirits", (-0.4, 1, 0.17)),
    "mali_house": ("places", (-0.42, 1, 0.27)),
    "reel_recorder": ("tools", (0.32, -1, 0.55)),
    "boat_hull": ("market", (0.64, -1, 0.66)),
}


def capture(path, direction, output, frame=None):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(path))
    scene = bpy.context.scene
    scene.frame_set(0)
    bpy.context.view_layer.update()
    return render_scene(direction, output, frame)


def render_scene(direction, output, frame=None):
    scene = bpy.context.scene
    bpy.context.view_layer.update()
    rotation = (-Vector(direction)).to_track_quat("-Z", "Y")
    if frame is None:
        points = [rotation.inverted() @ (obj.matrix_world @ Vector(corner))
                  for obj in scene.objects if obj.type == "MESH" for corner in obj.bound_box]
        low = Vector(map(min, zip(*points)))
        high = Vector(map(max, zip(*points)))
        span = high - low
        frame = rotation @ ((low + high) / 2), max(span.x, span.y) * 1.14
    origin, width = frame
    bpy.ops.object.camera_add(location=origin + Vector(direction).normalized() * width * 3)
    cam = bpy.context.object
    cam.rotation_euler = rotation.to_euler()
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = width
    cam.data.clip_start = 0.001
    cam.data.clip_end = width * 10
    scene.camera = cam
    for offset, color, energy in [
        ((-1, 1.4, 1.5), (1, .83, .60), 110),
        ((1, .25, -1), (.36, .74, 1), 65),
    ]:
        delta = rotation @ Vector(offset) * width
        bpy.ops.object.light_add(type="AREA", location=origin + delta)
        lamp = bpy.context.object
        lamp.rotation_euler = (-delta).to_track_quat("-Z", "Y").to_euler()
        lamp.data.color = color
        lamp.data.energy = energy * width ** 2
        lamp.data.size = width
    scene.world = bpy.data.worlds.new("Studio")
    scene.world.color = (.29, .33, .37)
    scene.view_settings.exposure = 0.65
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 5
    scene.cycles.max_bounces = 3
    scene.cycles.use_denoising = True
    scene.render.resolution_x = scene.render.resolution_y = 600
    scene.render.resolution_percentage = 100
    scene.render.filepath = str(output)
    bpy.ops.render.render(write_still=True)
    return frame


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    mode, *selection = sys.argv[sys.argv.index("--") + 1:]
    shots = SHOTS
    if selection:
        stem, = selection
        if not stem.isidentifier():
            raise ValueError("Expected one model stem")
        shots = {stem: SHOTS.get(stem, ("market", (.65, -1, .55)))}
    if mode not in ("before", "after"):
        raise ValueError("Pass -- before or -- after")
    for stem, (family, direction) in shots.items():
        path = ART / family / "exports" / (stem + ".glb")
        metadata = OUT / (stem + ".txt")
        if mode == "before":
            source, = (ART.parent / "assets").rglob(stem + ".glb")
            center, scale = capture(source, direction, OUT / (stem + "-before.png"))
            metadata.write_text(" ".join(map(str, [*center, scale])), encoding="ascii")
        else:
            *xyz, scale = map(float, metadata.read_text(encoding="ascii").split())
            capture(path, direction, OUT / (stem + "-after.png"), (Vector(xyz), scale))
