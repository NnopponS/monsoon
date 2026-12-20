"""A pinned rain-curled drawing with three paper colours, in school-local metres."""
from pathlib import Path
from math import sin, pi
import sys
from tempfile import TemporaryDirectory
import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0,str(HERE.parent/"hardware"))
from shutter import node, pin, surface, xyz
from compare import render_scene

path = HERE/"exports/school_poster.glb"
master = HERE/"masters/school_poster.blend"
colors = [(.47,.119,.056),(.047,.167,.25),(.51,.267,.044)]


def make(path,master,light=False):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    root = node("school_poster")
    mesh = bpy.data.meshes.new("FoldedPaper")
    obj = node("KiteDrawing",root,data=mesh)
    verts,faces,slots = [],[],[]
    # Narrow cut-paper border, faded kite and two short ribbons.
    for j in range(25):
        for i in range(19):
            u,v = i/18,j/24
            lift = .001+.035*(1-v)**7*(.32+.68*u)+.003*sin(3*pi*u)**2*(1-v)
            verts.append(xyz(((u-.5)*.34,(v-.5)*.44,lift)))
            if i==0 or j==0:
                continue
            k = j*19+i
            faces.append((k-20,k-19,k,k-1))
            x,y = i-9.5,j-15.5
            slot = 0
            if i in (1,18) or j in (1,24):
                slot = 1
            elif abs(x)/5+abs(y)/(5 if y>0 else 7)<1:
                slot = 1 if x*y>0 else 2
            elif 3<=j<=9 and abs(x-sin(j*.79)*1.5)<.74:
                slot = 2
            slots.append(slot)
    mesh.from_pydata(verts,[],faces)
    for mat in (surface("OldPaper",(.65,.526,.32),0,.97),surface("Pigment",colors[0],0,.92),
                surface("WaxCrayon",(.054,.117,.099),0,.95)):
        mesh.materials.append(mat)
    for f,slot in zip(mesh.polygons,slots):
        f.material_index = slot
    for x in (-.142,.142):
        pin(root,"DrawingPin",(x,.20,.002),.006,.005,mesh.materials[2])
    if light:
        modifier = obj.modifiers.new("Flat regions","DECIMATE")
        modifier.decimate_type = "DISSOLVE"
        modifier.angle_limit = .009
        modifier.delimit = {"MATERIAL"}
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier=modifier.name)
    bpy.ops.wm.save_as_mainfile(filepath=str(master))
    bpy.ops.export_scene.gltf(filepath=str(path),export_format="GLB")


if not path.exists() and not master.exists():
    make(path,master)
if not path.exists() or not master.exists():
    raise FileNotFoundError("Partial poster pair")
def samples(source):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(source))
    mesh = bpy.data.objects["KiteDrawing"]
    result = []
    for i in range(18):
        for j in range(24):
            x = ((i+.5)/18-.5)*.34
            z = ((j+.5)/24-.5)*.44
            hit,point,_,face = mesh.ray_cast((x,-.1,z),(0,1,0))
            assert hit
            result.append((mesh.data.polygons[face].material_index,point.y))
    return result


if "light" in sys.argv:
    from shutter import stats,glb
    import shutil
    original = samples(path)
    path = HERE/"alternatives"/path.name
    master = path.with_suffix(".blend")
    with TemporaryDirectory() as tmp:
        trial = Path(tmp)/path.name
        if not path.exists() and not master.exists():
            make(trial,trial.with_suffix(".blend"),True)
        else:
            assert master.exists()
            trial = path
        edited = samples(trial)
        delta = max(abs(x-y) for (_,x),(_,y) in zip(original,edited))
        print("POSTER",stats(glb(trial)),delta,flush=True)
        assert [s for s,_ in original]==[s for s,_ in edited]
        assert delta<.001 and stats(glb(trial))[0]<800
        if trial!=path:
            shutil.copyfile(trial,path)
            shutil.copyfile(trial.with_suffix(".blend"),master)


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(HERE.parent/"places/exports/school.glb"))
deps = bpy.context.evaluated_depsgraph_get()
scene = bpy.context.scene
locations = [(-2.60,1.54),(-1.063,1.58),(1.063,1.52)]
for x,y in locations:
    for dx in (-.165,0,.165):
        for dy in (-.21,0,.21):
            hit,loc,_,_,wall,_ = scene.ray_cast(deps,Vector((x+dx,-4,y+dy)),Vector((0,1,0)))
            print("FIT",x+dx,y+dy,wall.name if hit else "-",round(loc.y,3))
            assert hit and abs(loc.y+2.53)<.001
for i,(x,y) in enumerate(locations):
    before = set(scene.objects)
    bpy.ops.import_scene.gltf(filepath=str(path))
    root, = [o for o in set(scene.objects)-before if not o.parent]
    root.location = xyz((x,y,2.53))
    root.rotation_euler.y = (i-1)*.032
    drawing, = [o for o in root.children if o.name.startswith("KiteDrawing")]
    assert min(v.co.y for v in drawing.data.vertices)<-.03
    mat = drawing.data.materials[1].copy()
    drawing.data.materials[1] = mat
    mat.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value = (*colors[i],1)
render_scene((.14,-1,.046),(path.parent if "light" in sys.argv else HERE)/"school_poster.png",(xyz((-.77,1.89,2.53)),4.43))


