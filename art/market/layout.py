"""Compare two offline tree layouts. Never replace the named-node originals."""
from pathlib import Path
from collections import defaultdict
import sys
import bpy
from mathutils.kdtree import KDTree

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0,str(HERE.parent))
from check_models import glb,stats
from compare import capture


def load(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(path))
    bpy.context.view_layer.update()
    return [o for o in bpy.context.scene.objects if o.type=="MESH"]


def corners(objects):
    result = defaultdict(list)
    for obj in objects:
        m = obj.data
        m.calc_loop_triangles()
        for face in m.loop_triangles:
            material = m.materials[face.material_index].name
            for i in face.loops:
                pos = obj.matrix_world@m.vertices[m.loops[i].vertex_index].co
                uv = m.uv_layers.active.data[i].uv
                result[material].append((pos.copy(),uv.copy()))
    return result


def verify(before,after):
    assert before.keys()==after.keys()
    worst = 0
    for name,points in before.items():
        other = after[name]
        assert len(points)==len(other)
        tree = KDTree(len(other))
        for i,(p,uv) in enumerate(other):
            tree.insert(p,i)
        tree.balance()
        used = set()
        for p,uv in points:
            matches = [(dist,i) for _,i,dist in tree.find_range(p,.00002)
                       if i not in used and (other[i][1]-uv).length<.00002]
            assert matches,(name,p,uv)
            dist,i = min(matches)
            used.add(i)
            worst = max(worst,dist)
    return worst


def merge(objects,name):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.join()
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    bpy.context.object.name = name


def build(stem,mode):
    source = HERE/"exports"/(stem+".glb")
    folder = HERE/"alternatives"
    folder.mkdir(exist_ok=True)
    out = folder/(stem+"-"+mode+".glb")
    master = out.with_suffix(".blend")
    before = corners(load(source))
    if not master.exists() and not out.exists():
        groups = defaultdict(list)
        for obj in bpy.context.scene.objects:
            if obj.type=="MESH":
                assert not obj.parent and len(obj.data.materials)==1
                groups[obj.active_material.name if mode=="market" else "Distant"].append(obj)
        for name,objects in groups.items():
            merge(objects,name)
        bpy.ops.wm.save_as_mainfile(filepath=str(master))
        bpy.ops.export_scene.gltf(filepath=str(out),export_format="GLB")
    assert master.exists() and out.exists()
    objects = load(out)
    assert len(objects)==(5 if mode=="market" else 1)
    assert all(o.matrix_world.is_identity for o in objects)
    if mode=="market":
        assert all(len(o.data.materials)==1 for o in objects)
    a,b = glb(source),glb(out)
    assert stats(a)[0]==stats(b)[0] and stats(b)[1]==5
    assert {m["name"]:m for m in a["materials"]}=={m["name"]:m for m in b["materials"]}
    delta = verify(before,corners(objects))
    print("LAYOUT",stem,mode,stats(a),stats(b),delta,flush=True)
    if stem=="tree_v1":
        angle = (.5,-1,.24)
        frame = capture(source,angle,folder/"original.png")
        capture(out,angle,folder/(mode+".png"),frame)


if __name__=="__main__":
    for stem in sys.argv[sys.argv.index("--")+1:]:
        for mode in ("market","distant"):
            build(stem,mode)
