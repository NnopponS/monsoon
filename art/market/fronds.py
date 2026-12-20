"""Compare a continuous frond shade treatment against the hard cream tips."""
from pathlib import Path
import sys
import bpy

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0,str(HERE))
sys.path.insert(0,str(HERE.parent))
from flora import _palm_parts, _horizontal_crown_distance
from check_models import glb, stats, issues
from compare import capture

folder = HERE/"alternatives"
folder.mkdir(exist_ok=True)
source = HERE.parents[1]/"assets/models/flora/palm_v2.glb"
target = folder/"palm_v2.glb"
master = target.with_suffix(".blend")


def load(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(path))
    return bpy.data.objects["PalmTree"]


def shade():
    obj = load(source)
    mesh = obj.data
    _,crown = _palm_parts(obj)
    assert not mesh.color_attributes
    colors = mesh.color_attributes.new(name="Frond",type="FLOAT_COLOR",domain="CORNER")
    mesh.color_attributes.active_color = colors
    radius = [_horizontal_crown_distance(obj.matrix_world@v.co,crown) for v in mesh.vertices]
    extent = max(radius)
    for mat in mesh.materials:
        if mat.name not in ("leaf","leaf_dark"):
            continue
        tree = mat.node_tree
        base = tree.nodes.get("Principled BSDF").inputs["Base Color"]
        original = base.default_value[:]
        vertex = tree.nodes.new("ShaderNodeVertexColor")
        vertex.layer_name = colors.name
        tree.links.new(vertex.outputs["Color"],base)
        for f in mesh.polygons:
            if mesh.materials[f.material_index]!=mat:
                continue
            for i in f.loop_indices:
                r = radius[mesh.loops[i].vertex_index]/extent
                t = max(0,min(1,(r-.60)/.40))
                t = t*t*(3-2*t)
                colors.data[i].color = (*[c*(1+t*k) for c,k in zip(original,(5,2.6,1.9))],1)
    for f in mesh.polygons:
        if mesh.materials[f.material_index].name not in ("leaf","leaf_dark"):
            for i in f.loop_indices:
                colors.data[i].color = (1,1,1,1)
    bpy.ops.wm.save_as_mainfile(filepath=str(master))
    bpy.ops.export_scene.gltf(filepath=str(target),export_format="GLB")


if not target.exists() and not master.exists():
    shade()
assert master.exists() and target.exists()
a,b = glb(source),glb(target)
assert not list(issues(a,b)) and stats(a)==stats(b)
obj = load(target)
mesh = obj.data
attr = mesh.color_attributes.active_color
assert attr
samples = []
for f in mesh.polygons:
    if mesh.materials[f.material_index].name=="leaf":
        for i in f.loop_indices:
            samples.append(attr.data[i if attr.domain=="CORNER" else mesh.loops[i].vertex_index].color[1])
print("FROND",stats(b),min(samples),max(samples),len(set(samples)),flush=True)
assert .008<min(samples)<.011 and .03<max(samples)<.036 and len(set(samples))>25
angle = (.65,-1,.55)
frame = capture(HERE/"exports/palm_v0.glb",angle,folder/"palm0.png")
for stem,name in (("palm_v1","palm1"),("palm_v2","hard")):
    capture(HERE/"exports"/(stem+".glb"),angle,folder/(name+".png"),frame)
capture(target,angle,folder/"soft.png",frame)
