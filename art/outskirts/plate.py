"""Check the inset against the school as placed, with an eye-level approach."""
import sys
from pathlib import Path
from math import pi
import bpy
from mathutils import Matrix, Vector

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0,str(HERE.parent/"hardware"))
from shutter import node, block, pin, surface, xyz
from compare import render_scene

stem = "school_plate"
path = HERE/"exports"/(stem+".glb")
master = HERE/"masters"/(stem+".blend")


def make():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    rim = surface("OxidisedTrim",(.058,.114,.095),.12,.71)
    paper = surface("WarmEnamel",(.64,.575,.39),.13,.59)
    iron = surface("OldFastener",(.119,.073,.038),.62,.56)
    root = node(stem)
    block(root,"Lip",(0,0,.004),(1.338,.278,.008),rim,.003)
    block(root,"BlankEnamel",(0,0,.011),(1.307,.248,.006),paper,.002)
    for x in (-.626,.626):
        for y in (-.096,.096):
            pin(root,"Fixture",(x,y,.016),.007,.005,iron)
    bpy.ops.wm.save_as_mainfile(filepath=str(master))
    bpy.ops.export_scene.gltf(filepath=str(path),export_format="GLB")


def inspect():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(HERE.parent/"places"/"exports"/"school.glb"))
    flag = bpy.data.objects["Flag"]
    mesh = flag.data
    points = [flag.matrix_world@mesh.vertices[i].co for f in mesh.polygons
              if mesh.materials[f.material_index].name=="greenboard" for i in f.vertices]
    assert abs(min(p.y for p in points)+2.60)<.001
    bpy.ops.import_scene.gltf(filepath=str(path))
    plate = bpy.data.objects[stem]
    plate.location = xyz((0,3.55,2.60))
    bpy.context.view_layer.update()
    world = Matrix.Translation(xyz((16.5,-.42,55))) @ Matrix.Rotation(pi+.15,4,"Z")
    for obj in bpy.context.scene.objects:
        if not obj.parent:
            obj.matrix_world = world @ obj.matrix_world
    bpy.context.view_layer.update()
    scene = bpy.context.scene
    deps = bpy.context.evaluated_depsgraph_get()
    eye = world @ xyz((1,1.65,10))
    target = world @ xyz((0,3.55,2.614))
    for x in (-.59,0,.59):
        for y in (-.09,0,.09):
            aim = world @ xyz((x,3.55+y,2.614))
            hit,point,_,_,obj,_ = scene.ray_cast(deps,eye,(aim-eye).normalized())
            print("PLATE",x,y,obj.name if hit else "miss",flush=True)
            assert hit and obj.name=="BlankEnamel"
    render_scene(eye-target,HERE/"school_plate.png",(target-Vector((0,0,.45)),3.8))


if not path.exists() and not master.exists():
    make()
if not (path.exists() and master.exists()):
    raise FileNotFoundError("Partial school plate pair")
inspect()
