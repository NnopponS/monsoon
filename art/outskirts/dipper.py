"""One hollow enamel dipper balanced on the lips of both existing jar sizes."""
from pathlib import Path
import sys
import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0,str(HERE.parent/"hardware"))
from pier import node, surface, lathe, block
from compare import render_scene

target = HERE/"exports/dipper.glb"
master = HERE/"masters/dipper.blend"


def make():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    root = node("dipper")
    blue = surface("Enamel",(.043,.133,.215),.17,.29)
    cream = surface("Ivory",(.695,.585,.385),.12,.34)
    oak = surface("SplitBamboo",(.44,.222,.085),0,.7)
    binding = surface("Cord",(.105,.048,.017),.02,.88)
    cup = lathe("Scoop",16,[(.001,-.077,0),(.042,-.077,0),(.066,-.057,0),
                            (.076,-.01,0),(.079,-.007,0),(.078,0,0),(.073,0,1),
                            (.062,-.055,1),(.04,-.072,1),(.001,-.072,1)],[blue,cream])
    cup.parent = root
    block(root,"Grip",(.060,.009,0),(.494,.018,.025),oak,.003)
    for x in (-.075,.075,.267,.276):
        block(root,"Wrap",(x,.007,0),(.007,.026,.031),binding,.002)
    bpy.ops.wm.save_as_mainfile(filepath=str(master))
    bpy.ops.export_scene.gltf(filepath=str(target),export_format="GLB")


if not target.exists() and not master.exists():
    make()
if not target.exists() or not master.exists():
    raise FileNotFoundError("Partial dipper pair")
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
for index,(diameter,height) in enumerate(((.42,.62),(.46,.66))):
    centre = Vector((index*.625,0,0))
    before = set(scene.objects)
    bpy.ops.import_scene.gltf(filepath=str(HERE.parent/"kit/exports/jar.glb"))
    jar, = [o for o in set(scene.objects)-before if not o.parent]
    jar.location = centre
    jar.scale = (diameter/.34,diameter/.34,height/.56)
    before = set(scene.objects)
    bpy.ops.import_scene.gltf(filepath=str(target))
    root, = [o for o in set(scene.objects)-before if not o.parent]
    root.location = centre+Vector((0,0,height))
    bpy.context.view_layer.update()
    grip, = [o for o in root.children if o.name.startswith("Grip")]
    cup, = [o for o in root.children if o.name.startswith("Scoop")]
    reach = [(grip.matrix_world@v.co)-centre for v in grip.data.vertices]
    bottom = min(v.z for v in reach)
    assert max(v.co.xy.length for v in cup.data.vertices)<.095*diameter/.34*.98
    for sign in (-1,1):
        x = sign*.11*diameter/.34
        assert min(v.x for v in reach)<x<max(v.x for v in reach)
        start = centre+Vector((x,0,height-.0001))
        hit,point,_,_ = grip.ray_cast(grip.matrix_world.inverted()@start,Vector((0,0,1)))
        assert hit and abs((grip.matrix_world@point).z-bottom)<.00001
        rim, = [o for o in jar.children if o.name.startswith("SaltGlaze")]
        inv = rim.matrix_world.inverted()
        hit,point,_,_ = rim.ray_cast(inv@(start+Vector((0,0,.01))),Vector((0,0,-1)))
        assert hit and abs((rim.matrix_world@point).z-bottom)<.00001
        print("SUPPORT",diameter,x,bottom)
render_scene((.42,-1,.83),HERE/"dipper.png",(Vector((.362,0,.42)),1.28))
