"""Shop props in the local coordinate frames documented in TTD.md."""
from pathlib import Path
from math import sin, cos, pi, tau
import sys
import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(HERE))
from shutter import block, node, pin, xyz, surface, capture, glb, stats


def radio():
    root = node("ShopReceiver")
    block(root,"Bakelite",(0,.03,0),(.24,.15,.1),wood,.008)
    block(root,"Inset",(-.003,.033,.050),(.216,.121,.004),black,.002)
    for i in range(12):
        block(root,"Grille",(-.049,-.016+i*.009,.053),(.105,.0035,.003),bronze,0)
    block(root,"Scale",(.050,.063,.053),(.083,.031,.003),cream,0)
    for i in range(17):
        block(root,"Index",(.013+i*.0046,.075,.055),(.0008,.011 if i%4==0 else .006,.001),black,0)
    block(root,"Needle",(.036,.062,.056),(.002,.026,.001),red,0)
    for x,r in ((.026,.014),(.073,.019)):
        pin(root,"DialBezel",(x,.008,.054),r+.002,.005,bronze)
        pin(root,"Tuning",(x,.008,.058),r,.009,wood)
        block(root,"Indicator",(x,.008+r*.6,.063),(.0015,r*.58,.001),cream,0)
    for x in (-.075,.075):
        block(root,"CarryBracket",(x,.108,0),(.012,.010,.018),bronze,0)
    block(root,"FoldedStrap",(0,.114,0),(.16,.005,.014),black,.001)


def hatch():
    root = node("ChamberHatch")
    leaf = node("Hinge",root,(-.43,.02,0))
    for side in (-1,1):
        block(root,"SideFrame",(side*.46,.005,0),(.06,.03,.78),black)
        block(root,"EndFrame",(0,.005,side*.36),(.86,.03,.06),black)
        pin(root,"Barrel",(-.43,.044,side*.20),.012,.11,bronze)
        block(leaf,"Strap",(.082,.025,side*.20),(.158,.008,.047),black)
        for x in (.03,.136):
            pin(leaf,"Fastener",(x,.03,side*.20),.007,.006,bronze,"y")
    for i in range(6):
        block(leaf,"Plank",(.43,0,-.275+.11*i),(.852,.045,.108),wood if i%3 else worn,.002)
    block(leaf,"RingFoot",(.65,.027,-.058),(.085,.012,.034),black)
    pivot = node("RingHinge",leaf,(.65,.046,-.06))
    bpy.ops.mesh.primitive_torus_add(major_radius=.060,minor_radius=.015,major_segments=16,minor_segments=6)
    ring = bpy.context.object
    ring.parent = pivot
    ring.name = "PullRing"
    ring.location = xyz((0,0,.06))
    ring.data.materials.append(bronze)
    pivot.rotation_euler.x = -.08


def lantern():
    root = node("StormLantern")
    cage = node("Cage",root)
    pin(cage,"Reservoir",(0,-.061,0),.055,.028,red,"y")
    pin(cage,"Burner",(0,-.042,0),.042,.011,bronze,"y")
    pin(cage,"Cowl",(0,.054,0),.045,.019,black,"y")
    pin(cage,"Crown",(0,.069,0),.028,.012,bronze,"y")
    for i in range(6):
        a = i*tau/6
        block(cage,"Guard",(.043*cos(a),.001,.043*sin(a)),(.005,.098,.005),black,0)
    for s in (-1,1):
        block(cage,"BailSupport",(s*.047,-.004,0),(.008,.119,.012),red,.001)
        pin(cage,"BailPin",(s*.048,.047,0),.007,.012,bronze,"x")
    bail = node("BailPivot",root,(0,.047,0))
    for s in (-1,1):
        block(bail,"HandleSide",(s*.052,.040,0),(.004,.084,.004),black,0)
    block(bail,"HandleGrip",(0,.082,0),(.108,.006,.006),black,0)
    pin(root,"WarmCore",(0,0,0),.039,.092,cream,"y")
    shader = cream.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Emission Color"].default_value = (.91,.35,.052,1)
    shader.inputs["Emission Strength"].default_value = 2.6


def check(stem):
    scene = bpy.context.scene.objects
    def at(name, p):
        assert (scene[name].matrix_world.translation-xyz(p)).length < 1e-5
    if stem == "radio":
        at("Bakelite",(0,.03,0))
        assert (scene["Bakelite"].dimensions-Vector((.24,.1,.15))).length < 1e-5
    elif stem == "hatch":
        at("Hinge",(-.43,.02,0))
        assert abs(scene["PullRing"].matrix_world.translation.x-.22)<1e-5
        scene["Hinge"].rotation_mode = "XYZ"
        scene["Hinge"].rotation_euler.y = -pi/3
        bpy.context.view_layer.update()
        assert scene["PullRing"].matrix_world.translation.z>.55
        at("SideFrame",(-.46,.005,0))
    elif stem == "lantern":
        at("WarmCore",(0,0,0))
        assert scene["WarmCore"].parent.name=="StormLantern"
        assert sum(o.name.startswith("Guard") for o in scene)==6
        assert abs(scene["Reservoir"].dimensions.x-.11)<1e-5


if __name__ == "__main__":
    for stem in sys.argv[sys.argv.index("--")+1:]:
        master = HERE/"masters"/(stem+".blend")
        target = HERE/"exports"/(stem+".glb")
        if master.exists() or target.exists():
            raise FileExistsError(stem)
        bpy.ops.wm.read_factory_settings(use_empty=True)
        wood = surface("Teak",(.126,.060,.031),0,.85)
        worn = surface("Dry grain",(.184,.097,.047),0,.9)
        black = surface("Lamp black",(.027,.034,.031),.5)
        bronze = surface("Aged brass",(.31,.203,.093),.56)
        cream = surface("Ochre",(.81,.52,.213),0)
        red = surface("Oxide",(.34,.051,.022),.25)
        {"radio":radio,"hatch":hatch,"lantern":lantern}[stem]()
        bpy.context.view_layer.update()
        bpy.ops.wm.save_as_mainfile(filepath=str(master))
        bpy.ops.export_scene.gltf(filepath=str(target),export_format="GLB")
        capture(target,(.45,-1,1.4 if stem=="hatch" else .35),HERE/(stem+".png"))
        check(stem)
        with (HERE/"TTD.md").open("a",encoding="utf8") as log:
            log.write(f"\n- H03 {stem} reimport anchors PASS, triangles/primitives {stats(glb(target))}. Review {stem}.png.\n")

