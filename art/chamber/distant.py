"""Reduce only the bundle ties and tag fittings in a separate chamber copy."""
from pathlib import Path
import json
import sys
import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0,str(HERE))
from build import bundle, MARKS
from supports import measure, render_scene
from check_models import glb, stats, issues

out = HERE/"alternatives"
out.mkdir(exist_ok=True)
master = out/"chamber.blend"
target = out/"chamber.glb"
source = HERE/"exports/chamber.glb"


def read(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(path))
    return {o.name:o.matrix_world.copy() for o in bpy.context.scene.objects}


if not master.exists() and not target.exists():
    bpy.ops.wm.open_mainfile(filepath=str(HERE/"masters/chamber.blend"),load_ui=False,use_scripts=False)
    for i in range(26):
        parent = bpy.data.objects[f"Bound {i+1:02}"]
        old, = parent.children
        fresh = bundle(parent,i,distant=True)
        old.data = fresh.data
        bpy.data.objects.remove(fresh,do_unlink=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(master))
    bpy.ops.export_scene.gltf(filepath=str(target),export_format="GLB")

assert master.exists()
before,after = glb(source),glb(target)
assert not list(issues(before,after))
assert stats(after)[0]<stats(before)[0] and stats(after)[1]<=stats(before)[1]
original = read(source)
current = read(target)
assert original.keys()==current.keys()
for name,m in original.items():
    assert max(abs(v) for row in m-current[name] for v in row)<.00001,name
for name,pos in MARKS.items():
    assert (current[name].translation-Vector(pos)).length<.00001
rows = measure()
base = json.loads((HERE/"supports.json").read_text())
for name,row in rows.items():
    assert row["supported"]==base[name]["supported"] and row["base_centre_inside"]
    assert not row["wax_hits"] and not row["neighbours"] and max(map(abs,row["gap_mm"]))<.01
(out/"supports.json").write_text(json.dumps(rows,indent=2)+"\n")
print("DISTANT",stats(before),stats(after),min(r["wax_vertex_gap_mm"] for r in rows.values()),flush=True)
for obj in bpy.context.scene.objects:
    if obj.type=="MESH" and not obj.name.startswith(("Knotted cloth","Split planks","Clips and","Spent votives","Flame")):
        obj.hide_render=True
render_scene((.01,-1,.12),out/"shelf-front.png",(Vector((0,2.15,1.4)),6.45))
render_scene((.82,-1,.23),out/"shelf-detail.png",(Vector((.25,2.15,.85)),1.65))
