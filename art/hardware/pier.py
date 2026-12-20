"""Review-only pier mechanisms, in local metres."""
from math import tau, pi, sin, cos
from pathlib import Path
import sys

import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0,str(HERE))
from shutter import node, block, pin, surface, xyz, capture, glb, stats
from pickups import lathe


def beam(parent, name, start, end, r1, r2, mat):
    a,b = Vector(start),Vector(end)
    d = xyz(b-a)
    bpy.ops.mesh.primitive_cone_add(vertices=10, radius1=r1, radius2=r2, depth=d.length)
    obj = bpy.context.object
    obj.parent = parent
    obj.name = name
    obj.location = xyz((a+b)/2)
    obj.rotation_euler = d.to_track_quat("Z","Y").to_euler()
    obj.data.materials.append(mat)


def ring(parent, name, position, radius, wire, mat, axis):
    bpy.ops.mesh.primitive_torus_add(major_segments=20,minor_segments=6,
                                    major_radius=radius,minor_radius=wire)
    obj = bpy.context.object
    obj.parent = parent
    obj.location = xyz(position)
    obj.name = name
    obj.data.materials.append(mat)
    if axis == "x":
        obj.rotation_euler.y = pi/2
    elif axis == "z":
        obj.rotation_euler.x = pi/2
    return obj


def sluice():
    root = node("Sluice")
    for sign in (-1,1):
        x = sign*.42
        pin(root,"Post",(x,.325,0),.06,1.65,oak,"y")
        pin(root,"Moss",(x,-.019,0),.061,.107,moss,"y")
        block(root,"Bearing",(x,.78,0),(.128,.152,.154),iron)
        block(root,"SlideChannel",(x,.18,.12),(.078,1.15,.109),oak)
        pin(root,"Stud",(x,1.1,.06),.018,.024,brass)
    pin(root,"Lintel",(0,1.1,0),.05,1,oak,"x")
    panel = node("SlidingGate",root,(0,-.28,.12))
    for i in range(6):
        block(panel,"Board",(-.30+i*.12,0,0),(.118,.70,.09),oak if i%3 else dark)
    for i in range(4):
        block(panel,"Crosspiece",(0,-.24+i*.19,.05),(.78,.05,.05),iron)
    shaft = node("Windlass",root,(0,.78,0))
    pin(shaft,"Drum",(0,0,0),.07,.62,oak,"x")
    pin(shaft,"Axle",(0,0,0),.031,1.15,iron,"x")
    for sign in (-1,1):
        pin(shaft,"Band",(.28*sign,0,0),.074,.037,iron,"x")
    node("GearMount",shaft,(-.527,0,0))
    pin(shaft,"KeyedHub",(-.527,0,0),.044,.073,brass,"x")
    # The source wheel centre intersects the post. Retain the source anchor as a
    # socket and offset the actual wheel beyond its bearing.
    node("WheelSocket",shaft,(.42,0,0))
    wheel = node("Sluice_wheel",shaft,(.532,0,0))
    ring(wheel,"Rim",(0,0,0),.115,.021,iron,"x")
    for i in range(3):
        s,c = .115*sin(i*pi/3),.115*cos(i*pi/3)
        beam(wheel,"Spoke",(0,-s,-c),(0,s,c),.011,.011,brass)
    pin(wheel,"Knob",(.061,0,.115),.016,.116,oak,"x")
    beam(root,"GreaseLine",(-.42,.95,.054),(-.42,.2,.10),.017,.017,brass)
    for i in range(14):
        link = ring(root,"Chain",(-.18,.74-i*.052,.074),.024,.005,iron,"z" if i%2 else "x")
        link.scale.y = 1.45
    pin(panel,"ChainEye",(-.18,.345,-.032),.018,.065,brass)


def bell():
    post = node("SlipBellPost")
    beam(post,"Timber",(0,0,0),(-.018,1.87,.016),.076,.071,oak)
    beam(post,"TenonedArm",(-.38,1.72,.02),(.095,1.77,.02),.047,.042,oak)
    beam(post,"Brace",(-.01,1.50,.02),(-.25,1.73,.02),.025,.030,dark)
    for i in range(5):
        ring(post,"Whipping",(-.018,1.744+i*.012,.016),.074,.006,rope,"y")
    pin(post,"IronEye",(-.32,1.695,.02),.015,.07,iron,"y")
    pivot = node("SwingingCastBell",post,(-.32,1.66,.02))
    shell = lathe("FlaredBronzeShell",24,[
        (.033,-.07,0),(.057,-.09,0),(.076,-.16,0),(.106,-.211,0),(.12,-.237,1),
        (.131,-.231,1),(.132,-.218,0),(.115,-.206,0),(.084,-.15,0),
        (.072,-.083,1),(.062,-.048,0),(.020,-.035,0),(.017,0,0),(.009,0,0),
        (.009,-.063,0)], [brass,bright])
    shell.parent = pivot
    beam(pivot,"BellClapper",(0,-.058,0),(0,-.252,0),.009,.018,iron)
    beam(pivot,"LinenPull",(0,-.24,0),(.015,-.42,.008),.01,.011,rope)
    tether = node("KnottedMarkedEvidence",post)
    path = []
    for i in range(61):
        q = i/60
        a = -.4+q*tau*2.3
        path.append(Vector((.083*cos(a)-.012,.81+.115*q,.083*sin(a)+.01)))
    end = path[-1]
    for i in range(1,21):
        q = i/20
        path.append(end+Vector((-.020*sin(tau*q),-.025*(1-cos(tau*q))-.04*q,.032*sin(tau*q)+.035*q)))
    tail = path[-1]
    for i in range(1,11):
        q = i/10
        path.append(tail+Vector((-.022*sin(pi*q),-.32*q,.028*sin(pi*q)+.012*q)))
    curve = bpy.data.curves.new("Hitch","CURVE")
    curve.dimensions = "3D"
    curve.bevel_depth = .017
    curve.bevel_resolution = 1
    spline = curve.splines.new("POLY")
    spline.points.add(len(path)-1)
    for point, pos in zip(spline.points,path):
        point.co = (*xyz(pos),1)
    obj = node("CirclingTimber",tether,data=curve)
    obj.data.materials.append(rope)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.convert(target="MESH")
    tag = block(tether,"NotchedMarker",path[-1]-Vector((0,.036,0)),(.067,.094,.016),dark)
    tag.rotation_euler.y = -.13
    for i in range(3):
        block(tag,"Score",(-.015+i*.013,0,.008),(.003,.046,.002),rope,0)


def check(stem):
    scene = bpy.context.scene.objects
    if stem == "bell":
        pivot = scene["SwingingCastBell"]
        assert (pivot.location-xyz((-.32,1.66,.02))).length<1e-5
        fixed = scene["NotchedMarker"]
        moving = scene["LinenPull"]
        axis = "y"
    else:
        pivot = scene["Windlass"]
        assert (scene["GearMount"].matrix_world.translation-xyz((-.527,.78,0))).length<1e-5
        fixed = scene["Post"]
        moving = scene["Knob"]
        axis = "x"
        gate = scene["SlidingGate"]
        gate.location.z += .2
        bpy.context.view_layer.update()
        assert abs(scene["Board"].matrix_world.translation.z+.08)<1e-5
    anchor = fixed.matrix_world.translation.copy()
    rest = moving.matrix_world.translation.copy()
    pivot.rotation_mode = "XYZ"
    for a in (-.25,.25):
        setattr(pivot.rotation_euler,axis,a)
        bpy.context.view_layer.update()
        assert (fixed.matrix_world.translation-anchor).length<1e-5
        assert (moving.matrix_world.translation-rest).length>.02


if __name__ == "__main__":
    for stem in sys.argv[sys.argv.index("--")+1:]:
        master = HERE/"masters"/(stem+".blend")
        target = HERE/"exports"/(stem+".glb")
        if master.exists() or target.exists():
            raise FileExistsError(stem)
        bpy.ops.wm.read_factory_settings(use_empty=True)
        oak = surface("Oiled oak",(.176,.081,.034),0,.82)
        dark = surface("Wet end grain",(.086,.036,.015),0,.9)
        rope = surface("Hemp",(.48,.305,.134),0,.96)
        moss = surface("Algae",(.064,.084,.033),0,.9)
        iron = surface("Rail",(.061,.093,.087),.55)
        brass = surface("Aged bronze",(.33,.17,.051),.61,.48)
        bright = surface("Edge",(.55,.33,.097),.59,.36)
        {"bell":bell,"sluice":sluice}[stem]()
        bpy.context.view_layer.update()
        bpy.ops.wm.save_as_mainfile(filepath=str(master))
        bpy.ops.export_scene.gltf(filepath=str(target),export_format="GLB")
        capture(target,(.72,-1,.34) if stem=="sluice" else (-.46,-1,.09),HERE/(stem+".png"))
        check(stem)
        with (HERE/"TTD.md").open("a",encoding="utf8") as log:
            log.write(f"\n- {stem} reimport motion checks passed. Triangles/primitives {stats(glb(target))}. Review {stem}.png.\n")
