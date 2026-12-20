"""Separate rigid basket penetrations from strap contact over a Walk cycle."""
from pathlib import Path
import sys
import json
import tempfile
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0,str(HERE))
from gear import FIT, render_scene, make
from webbing import textile

SOFT = 'soft' in sys.argv
SUFFIX = '-soft' if SOFT else '-fit'


def tree(objects):
    vertices,faces = [],[]
    deps = bpy.context.evaluated_depsgraph_get()
    for obj in objects:
        ev = obj.evaluated_get(deps)
        base = len(vertices)
        vertices.extend(ev.matrix_world@v.co for v in ev.data.vertices)
        ev.data.calc_loop_triangles()
        faces.extend(tuple(i+base for i in f.vertices) for f in ev.data.loop_triangles)
    return BVHTree.FromPolygons(vertices,faces,all_triangles=True)


def measure(body,path,refit):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(HERE.parent/"people"/"exports"/(body+".glb")))
    scene = bpy.context.scene
    rig, = [o for o in scene.objects if o.type=="ARMATURE"]
    skin = [o for o in scene.objects if o.type=="MESH" and o.find_armature()]
    action = bpy.data.actions["Walk"]
    rig.animation_data.use_nla = False
    rig.animation_data.action = action
    rig.animation_data.action_slot = action.slots[0]
    bpy.ops.import_scene.gltf(filepath=str(path))
    root = bpy.data.objects["carry_basket"]
    ratio = FIT[body]["top"][0]/1.76971
    root.location = (.185,.336,1.08*ratio) if refit else (.2,.275,1.08*ratio)
    if refit:
        root.location.z -= .004 if body=="player" else .009
    if SOFT:
        root.location.z -= .007
    root.scale.z = ratio
    bpy.context.view_layer.update()
    vessel = tree([bpy.data.objects["TaperedWeave"]])
    sling = tree([bpy.data.objects["BoundSling"]])
    cord = bpy.data.objects["BoundSling"]
    high = [cord.matrix_world@v.co for v in cord.data.vertices
            if (cord.matrix_world@v.co).z>1.405*ratio]
    for edge in cord.data.edges:
        a,b = [cord.matrix_world@cord.data.vertices[i].co for i in edge.vertices]
        if min(a.z,b.z)>1.37*ratio and (a-b).length>.04:
            high.extend(a.lerp(b,i/8) for i in range(1,8))
    records = []
    start,end = map(round,action.frame_range)
    for frame in range(start,end+1):
        scene.frame_set(frame)
        surface = tree(skin)
        wrist = max((rig.matrix_world@rig.pose.bones["wrist_"+side].head for side in "LR"),key=lambda p:p.x)
        records.append((frame,round(wrist.y,5),len(surface.overlap(vessel)),len(surface.overlap(sling)),
                        round(min(surface.find_nearest(p)[3] for p in high)*1000,2)))
    print("CONTACT",body,"peak vessel/sling",max(r[2] for r in records),max(r[3] for r in records),"closest shoulder mm",min(r[4] for r in records),max(r[4] for r in records),flush=True)
    if "probe" in sys.argv:
        return records
    for label,fn in (("forward",max),("back",min)):
        peak = fn(records,key=lambda r:r[1])[0]
        scene.frame_set(peak)
        if refit and label=="forward":
            render_scene((.42,1,.19),HERE/(body+"-front"+SUFFIX+".png"),(Vector((.09,0,1.2*ratio)),1.14))
        render_scene((.82,-1,.16),HERE/(body+"-"+label+(SUFFIX if refit else "")+".png"),(Vector((.09,0,1.2*ratio)),1.14))
    return records


def test(path,refit):
    report = {body:measure(body,path,refit) for body in ("player","villager_b")}
    if "probe" not in sys.argv:
        output = HERE/("sling"+SUFFIX+".json" if refit else "sling.json")
        output.write_text(json.dumps(report,indent=2)+"\n")
    return report


if "refit" in sys.argv:
    with tempfile.TemporaryDirectory() as tmp:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        make("carry_basket",True)
        if SOFT:
            bpy.data.objects.remove(bpy.data.objects["BoundSling"],do_unlink=True)
            textile(bpy.data.objects["carry_basket"],bpy.data.materials["RattanBinding"],bpy.data.materials["UndyedCotton"])
        path = Path(tmp)/("webbing.glb" if SOFT else "carry_basket.glb")
        bpy.ops.export_scene.gltf(filepath=str(path),export_format="GLB")
        if "save" in sys.argv:
            bpy.ops.wm.save_as_mainfile(filepath=str(path.with_suffix(".blend")))
        report = test(path,True)
        assert all(not v and not s and gap<10 for rows in report.values() for f,y,v,s,gap in rows)
        if "save" in sys.argv:
            import shutil
            dest = HERE/"alternatives"
            dest.mkdir(exist_ok=True)
            if any(dest.glob(path.stem+".*")):
                raise FileExistsError("Preserve previous alternative")
            for item in (path,path.with_suffix(".blend")):
                shutil.copyfile(item,dest/item.name)
else:
    test(HERE/"exports/carry_basket.glb",False)



