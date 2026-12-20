"""Batch the entrance within pivot groups, keeping independently tested parts intact."""
from pathlib import Path
import sys
from collections import Counter
import bpy
from mathutils.bvhtree import BVHTree

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0,str(HERE))
from shutter import verify, capture, xyz, stats, glb

source = HERE/"exports/entrance.glb"
target = HERE/"alternatives/entrance.glb"
master = target.with_suffix(".blend")


def load(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(path))
    bpy.context.view_layer.update()


def snapshot():
    data = Counter()
    for o in bpy.context.scene.objects:
        if o.type!="MESH":
            continue
        m = o.data
        m.calc_loop_triangles()
        for t in m.loop_triangles:
            points = [o.matrix_world@m.vertices[i].co for i in t.vertices]
            data[(o.parent.name,m.materials[t.material_index].name,
                  tuple(sorted(tuple(round(x,4) for x in p) for p in points)))] += 1
    return data


def batch(parent,select,label):
    bpy.ops.object.select_all(action="DESELECT")
    items = [o for o in bpy.data.objects[parent].children if o.type=="MESH" and select(o.name)]
    for obj in items:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = items[0]
    bpy.ops.object.join()
    bpy.context.object.name = label


def tree(o):
    return BVHTree.FromPolygons([o.matrix_world@v.co for v in o.data.vertices],
                                [tuple(p.vertices) for p in o.data.polygons])


def sweep():
    objects = bpy.context.scene.objects
    fixed = [tree(objects["Keeper"+key]) for key in
             ("Spine","Wing","Wing.001","Shim","Rivet","Rivet.001","Lip","Lip.001","Face")]
    assert len(fixed)==9
    bolt = objects["FieldSlidingBolt"]
    for i in range(128):
        bolt.location.x = -.001*i
        bpy.context.view_layer.update()
        tongue = tree(objects["HandForgedTongue"])
        assert not any(tongue.overlap(k) for k in fixed),i
    bolt.location.x = 0
    bpy.context.view_layer.update()


load(source)
baseline = snapshot()
if not target.exists() and not master.exists():
    batch("EntranceSlot",lambda n:not n.startswith(("Keeper","OpalGlass","ShieldedLens")),"FixedTrim")
    batch("GateHardware",lambda n:True,"PlateAndGuides")
    batch("OperatingMarketShutter",lambda n:n.startswith("Rib"),"RibbedTrim")
    bpy.context.view_layer.update()
    bpy.ops.wm.save_as_mainfile(filepath=str(master))
    bpy.ops.export_scene.gltf(filepath=str(target),export_format="GLB")
assert master.exists()
load(target)
after = snapshot()
print("DIFFERENCE",sum((baseline-after).values()),flush=True)
assert baseline==after
verify()
sweep()
print("ENTRANCE",stats(glb(source)),stats(glb(target)),flush=True)
for side in (-1,1):
    capture(target,(-.28,side,.22),target.parent/("street.png" if side<0 else "inside.png"),
            (xyz((1.42,1.01,.16)),.66))

