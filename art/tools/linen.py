"""Stage only a simplified pillow. Check untouched faces after GLB reimport."""
import sys
from pathlib import Path
from tempfile import TemporaryDirectory
import shutil
import struct
import bpy
import bmesh
from mathutils import Vector

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path[:0] = [str(HERE), str(HERE.parent)]
from room_audit import measure, load
from check_models import glb
from compare import render_scene


def images(path):
    doc = glb(path)
    data = path.read_bytes()
    base = 28 + struct.unpack_from("<I", data, 12)[0]
    for img in doc.get("images", []):
        view = doc["bufferViews"][img["bufferView"]]
        start = base + view.get("byteOffset", 0)
        yield data[start:start+view["byteLength"]]


def fixed():
    faces = []
    for obj in bpy.context.scene.objects:
        if obj.type != "MESH":
            continue
        mesh = obj.data
        for face in mesh.polygons:
            mat = mesh.materials[face.material_index].name
            if mat == "linen":
                continue
            corners = []
            for i in face.loop_indices:
                v = mesh.vertices[mesh.loops[i].vertex_index]
                corners.append((*v.co, *(c for uv in mesh.uv_layers for c in uv.data[i].uv)))
            faces.append((obj.name, mat, min(corners[i:]+corners[:i] for i in range(3))))
    return sorted(faces)


def isolate():
    obj = bpy.data.objects["room_set"]
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_mode(type="FACE")
    bpy.ops.mesh.select_all(action="DESELECT")
    obj.active_material_index = obj.data.materials.find("linen")
    assert obj.active_material_index >= 0
    bpy.ops.object.material_slot_select()


def preview(path, output):
    load(path)
    isolate()
    bpy.ops.mesh.select_all(action="INVERT")
    bpy.ops.mesh.delete(type="FACE")
    bpy.ops.object.mode_set(mode="OBJECT")
    for obj in bpy.context.scene.objects:
        obj.hide_render = obj.name != "room_set"
    render_scene((-.6,-1,.53),output,(Vector((1.31,.075,.471)),.72))


source = HERE/"exports/room_set.glb"
out = HERE/"alternatives"
with TemporaryDirectory() as folder:
    path = Path(folder)/source.name
    transforms = load(source)
    original = fixed()
    isolate()
    mesh = bpy.context.edit_object.data
    def bounds():
        points = [v.co.copy() for v in bmesh.from_edit_mesh(mesh).verts if v.select]
        return [(min(axis),max(axis)) for axis in zip(*points)]
    target = bounds()
    bpy.ops.mesh.remove_doubles(threshold=0.000001)
    bpy.ops.mesh.decimate(ratio=.32)
    reduced = bounds()
    for v in bmesh.from_edit_mesh(mesh).verts:
        if v.select:
            for i, ((a,b),(lo,hi)) in enumerate(zip(target,reduced)):
                v.co[i] = a + (b-a)*(v.co[i]-lo)/(hi-lo)
    bmesh.update_edit_mesh(mesh)
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.ops.wm.save_as_mainfile(filepath=str(path.with_suffix(".blend")))
    bpy.ops.export_scene.gltf(filepath=str(path),export_format="GLB",export_extras=True)
    assert load(path) == transforms
    assert fixed() == original
    assert list(images(source)) == list(images(path))
    linen, = [r for r in measure() if r["material"]=="linen"]
    print("LINEN", linen)
    assert linen["bounds_mm"] == [1040,-100,418.5,1580,250,523.5]
    assert linen["triangles"] < 400
    for file in (source,path):
        preview(file, out/("linen-before.png" if file==source else "linen-after.png"))
    for file in (path,path.with_suffix(".blend")):
        shutil.copyfile(file,out/file.name)


