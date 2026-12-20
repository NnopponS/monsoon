"""Print the occupied material bounds of each hall in local Godot metres."""
from pathlib import Path
import bpy

for stem in ("school","temple"):
    path = Path(__file__).resolve().parents[1]/"places"/"exports"/(stem+".glb")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(path))
    for obj in bpy.context.scene.objects:
        if obj.type!="MESH":
            continue
        for i,material in enumerate(obj.data.materials):
            points = [obj.matrix_world@obj.data.vertices[v].co for f in obj.data.polygons
                      if f.material_index==i for v in f.vertices]
            if points:
                axes = zip(*[(p.x,p.z,-p.y) for p in points])
                print("HALL",stem,obj.name,material.name,[(round(min(a),3),round(max(a),3)) for a in axes])
