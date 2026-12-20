"""Remaining fixtures, with source-specific anchors and separable glass and wheel."""
from pathlib import Path
from math import pi,cos,sin
import sys
import bpy
from mathutils import Vector,Matrix

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0,str(HERE))
from pier import node, surface, pin, block, beam, ring, lathe, xyz, stats, glb
from compare import render_scene


def lamp(root):
    block(root,"Sign_lamp_arm",(.62,3.08,-2.03),(.047,.055,.56),iron)
    block(root,"WallShoe",(.62,3.065,-1.771),(.128,.198,.041),iron)
    beam(root,"Knee",(.62,2.995,-1.79),(.62,3.063,-2.059),.012,.012,brass)
    for side in (-1,1):
        pin(root,"Bolt",(.62+side*.042,3.07,-1.796),.009,.014,brass)
    hood = lathe("Sign_lamp_hood",16,[(.145,-.051,1),(.147,-.043,0),
                 (.069,.051,0),(.001,.051,0),(.001,.044,1),(.065,.043,1),
                 (.137,-.043,1),(.137,-.051,1)],[iron,brass])
    hood.parent = root
    hood.location = xyz((.62,3.035,-2.28))
    pin(root,"Socket",(.62,3.086,-2.28),.049,.06,iron,"y")
    pin(root,"Sign_lamp_glass",(.62,2.98,-2.28),.102,.014,
        surface("AmberGlass",(.94,.647,.287),.07,.32),"y")
    ring(root,"Retainer",(.62,2.98,-2.28),.103,.006,brass,"y")
    pin(root,"Housing",(.62,3.004,-2.28),.108,.04,iron,"y")


def pipework(root):
    # World-facing offsets about the pump origin, independent of its quarter turn.
    # The building already includes the vertical leg at X -2.25.
    pin(root,"ElbowSleeve",(-2.145,.50,0),.115,.345,iron,"x")
    pin(root,"UpperBand",(-2.25,.426,0),.12,.10,rust,"y")
    pin(root,"LowerBand",(-2.25,.02,0),.117,.126,rust,"y")
    beam(root,"Intake",(-2.25,0,0),(-3.49,-.332,0),.092,.092,iron)
    for t in (.19,.87):
        beam(root,"Ferrule",(-2.25-1.24*t,-.332*t,0),
             (-2.25-1.24*(t+.05),-.332*(t+.05),0),.106,.106,rust)
    pin(root,"Outlet",(0,.5,-1.6),.06,2.2,rust,"x")
    for x in (-1.1,-.55,.6,1.1):
        pin(root,"Coupling",(x,.5,-1.6),.075,.14,iron,"x")
    for x in (-.84,.82):
        block(root,"Saddle",(x,.5,-1.457),(.048,.087,.263),iron)
        ring(root,"Clamp",(x,.5,-1.6),.061,.008,brass,"x")
    pin(root,"ValveStem",(.6,.59,-1.6),.022,.18,brass,"y")
    pin(root,"ValveSeat",(.6,.67,-1.6),.033,.104,iron)
    wheel = node("Pump_valve_wheel",root,(.6,.67,-1.6))
    ring(wheel,"Grip",(0,0,0),.086,.014,rust,"z")
    for i in range(3):
        a = i*2*pi/3
        beam(wheel,"Spoke",(0,0,0),(.084*cos(a),.084*sin(a),0),.011,.009,rust)
    pin(wheel,"Axle",(0,0,0),.025,.042,brass)
    # Fixed fittings can share geometry. Leave named joints and pivot untouched.
    bpy.ops.object.select_all(action="DESELECT")
    for part in root.children:
        if part.type=="MESH" and part.name!="ValveStem":
            part.select_set(True)
    bpy.context.view_layer.objects.active = bpy.data.objects["Intake"]
    bpy.ops.object.join()
    bpy.context.object.name = "FixedIntakeAndOutlet"


for stem,author,reference,direction,frame in (
    ("sign_lamp",lamp,"mali_house",(-.32,1,-.24),(xyz((.62,3.04,-2.15)),.87)),
    ("pump_pipes",pipework,"pump_house",(-.72,1,.35),(xyz((-1,.51,-.68)),5.55))):
    master = HERE/"masters"/(stem+".blend")
    target = HERE/"exports"/(stem+".glb")
    if not master.exists() and not target.exists():
        bpy.ops.wm.read_factory_settings(use_empty=True)
        iron = surface("DulledSteel",(.067,.092,.091),.44,.61)
        brass = surface("OldBrass",(.363,.203,.077),.59,.53)
        rust = surface("RedOxide",(.279,.068,.027),.39,.72)
        author(node(stem))
        bpy.ops.wm.save_as_mainfile(filepath=str(master))
        bpy.ops.export_scene.gltf(filepath=str(target),export_format="GLB")
    assert master.exists() and target.exists()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(target))
    objs = bpy.data.objects
    if stem=="sign_lamp":
        assert (objs["Sign_lamp_glass"].location-xyz((.62,2.98,-2.28))).length<.00001
        assert (objs["Sign_lamp_hood"].location-objs["Sign_lamp_glass"].location).length<.056
    else:
        wheel = objs["Pump_valve_wheel"]
        assert (wheel.location-xyz((.6,.67,-1.6))).length<.00001 and len(wheel.children)==5
        assert objs["ValveStem"].parent!=wheel
    old = set(bpy.context.scene.objects)
    bpy.ops.import_scene.gltf(filepath=str(HERE.parent/"places"/"exports"/(reference+".glb")))
    if stem=="pump_pipes":
        for obj in set(bpy.context.scene.objects)-old:
            if not obj.parent:
                obj.matrix_world = Matrix.Rotation(pi/2,4,"Z")@obj.matrix_world
    print("FIXTURE",stem,stats(glb(target)),flush=True)
    render_scene(direction,HERE/(stem+".png"),frame)
