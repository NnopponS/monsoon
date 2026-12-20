"""Test static pickups and stall produce without changing the named originals."""
from pathlib import Path
import sys
from collections import defaultdict
from tempfile import TemporaryDirectory
import shutil
import bpy
import struct

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0,str(HERE))
from layout import load, merge, stats, glb, capture
from mathutils.kdtree import KDTree

OUT = HERE/"alternatives"


def images(path,doc):
    raw = path.read_bytes()
    start = 28+struct.unpack_from("<I",raw,12)[0]
    result = []
    for image in doc.get("images",[]):
        view = doc["bufferViews"][image["bufferView"]]
        pos = start+view.get("byteOffset",0)
        result.append(raw[pos:pos+view["byteLength"]])
    return result


def signature(objects):
    table = defaultdict(list)
    for o in objects:
        mesh = o.data
        mesh.calc_loop_triangles()
        uv = mesh.uv_layers.active
        color = mesh.color_attributes.active_color
        transform = o.matrix_world.to_3x3().inverted().transposed()
        for t in mesh.loop_triangles:
            material = mesh.materials[t.material_index].name
            for i in t.loops:
                v = mesh.loops[i].vertex_index
                tint = tuple(color.data[i if color.domain=="CORNER" else v].color) if color else ()
                tex = tuple(uv.data[i].uv) if uv else ()
                normal = transform@mesh.corner_normals[i].vector
                table[material,bool(tex),bool(tint)].append((o.matrix_world@mesh.vertices[v].co,
                                                            (*tex,*tint,*normal.normalized())))
    return table


def match(a,b):
    assert a.keys()==b.keys(),(a.keys(),b.keys())
    for key,rows in a.items():
        choices = b[key]
        assert len(rows)==len(choices)
        tree = KDTree(len(choices))
        for i,(p,_) in enumerate(choices):
            tree.insert(p,i)
        tree.balance()
        used = set()
        for p,data in rows:
            matches = [(d,i) for _,i,d in tree.find_range(p,.00001) if i not in used
                       and max(abs(x-y) for x,y in zip(data,choices[i][1]))<.001]
            assert matches,(key,p,data)
            used.add(min(matches)[1])


def run(stem,tmp):
    assert stem in ("flowers","bananas","goods_bag","kite","basket")
    source = HERE/"exports"/(stem+".glb")
    dest = OUT/source.name
    master = dest.with_suffix(".blend")
    objects = load(source)
    initial = signature(objects)
    trial = dest
    if not dest.exists() and not master.exists():
        trial = tmp/source.name
        groups = defaultdict(list)
        for obj in objects:
            assert obj.parent is None and not obj.find_armature()
            groups[bool(obj.data.uv_layers),bool(obj.data.color_attributes)].append(obj)
        for i,group in enumerate(groups.values()):
            merge(group,stem+"Surface"+str(i))
        bpy.ops.wm.save_as_mainfile(filepath=str(trial.with_suffix(".blend")))
        bpy.ops.export_scene.gltf(filepath=str(trial),export_format="GLB")
    objects = load(trial)
    assert all(o.matrix_world.is_identity for o in objects)
    match(initial,signature(objects))
    a,b = glb(source),glb(trial)
    assert stats(a)[0]==stats(b)[0] and stats(a)[1]>stats(b)[1]
    assert {m["name"]:m for m in a["materials"]}=={m["name"]:m for m in b["materials"]}
    assert images(source,a)==images(trial,b)
    assert a.get("textures")==b.get("textures")
    print("STATIC",stem,stats(a),stats(b),flush=True)
    if trial!=dest:
        shutil.copyfile(trial,dest)
        shutil.copyfile(trial.with_suffix(".blend"),master)
    if stem=="flowers" or "render" in sys.argv:
        frame = capture(source,(.65,-1,.55),OUT/("buds.png" if stem=="flowers" else stem+"-before.png"))
        capture(dest,(.65,-1,.55),OUT/(stem+".png"),frame)


with TemporaryDirectory() as folder:
    for name in sys.argv[sys.argv.index("--")+1:]:
        if name!="render":
            run(name,Path(folder))
