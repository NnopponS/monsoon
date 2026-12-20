"""Staged wharf and home modules. Godot local metres relative to each placement."""
from math import tau, cos, sin, pi, copysign
from pathlib import Path
import sys
import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(HERE.parent/"hardware"))
from shutter import node, block, pin, surface, xyz, capture, glb, stats
from pier import beam, ring
from pickups import lathe


def rail(root):
    for x in (0,1.9):
        block(root,"Post",(x,.42,0),(.09,.84,.09),oak)
        block(root,"Boot",(x,.075,0),(.092,.15,.092),wet,0)
        for i in range(3):
            ring(root,"Lashing",(x,.75-.06*x/1.9+i*.022,0),.060,.011,hemp,"y")
    last = Vector((0,.78,0))
    for i in range(1,9):
        t = i/8
        end = Vector((1.9*t,.78-.06*t-.11*sin(pi*t),0))
        beam(root,"Rope",last,end,.035,.035,hemp)
        last = end


def jar(root):
    vessel = lathe("SaltGlaze",16,[
        (.116,0,0),(.132,.027,0),(.17,.29,1),(.167,.38,0),(.155,.441,1),
        (.118,.497,0),(.110,.531,1),(.126,.538,1),(.124,.56,0),
        (.101,.56,0),(.095,.493,0),(.143,.39,0),(.155,.29,0),(.106,.018,0)
    ],[clay,green])
    vessel.parent = root
    pin(root,"Foot",(0,.009,0),.113,.018,clay,"y")


def pier_lamp(root):
    block(root,"HirePost",(0,.95,0),(.1,1.90,.1),oak)
    block(root,"Ferrule",(0,1.775,0),(.128,.056,.128),iron)
    block(root,"Diffuser",(0,1.95,0),(.189,.264,.189),paper)
    for s in (-1,1):
        block(root,"Cap",(0,1.95+s*.141,0),(.22,.018,.22),green)
        for t in (-1,1):
            block(root,"Frame",(.098*s,1.95,.098*t),(.013,.28,.013),iron,0)
    for y in (1.863,2.037):
        block(root,"Band",(0,y,0),(.201,.011,.201),oak,0)
    node("LightSocket",root,(0,1.95,0))


def rice(root):
    for index,(x,y,z,w,d,h,yaw) in enumerate([
            (0,0,0,.81,.53,.30,.10),(-.95,-.09,-.35,.65,.42,.29,-.18),
            (-.78,-.1,.02,.64,.40,.28,.20)]):
        bag = node("Bundle",root,(x,y,z))
        bag.rotation_euler.z = yaw
        verts,faces,slots = [],[],[]
        for row,r in enumerate((.72,.88,1,.99,.90,.71,.14)):
            for i in range(20):
                a = tau*i/20
                f = row/6
                k = .5*r*(1-.065*cos(3*a+f*.5)**6*f)
                verts.append((copysign(abs(cos(a))**.72,cos(a))*w*k,
                              copysign(abs(sin(a))**.72,sin(a))*d*k,h*f))
                if row:
                    j = row*20+i
                    n = row*20+(i+1)%20
                    faces.append((j-20,n-20,n,j))
                    slots.append(2 if i in (3,13) else int(i%4==0))
        faces.extend([tuple(reversed(range(20))),tuple(range(120,140))])
        mesh = bpy.data.meshes.new("Woven freight")
        mesh.from_pydata(verts,[],faces)
        for mat in (hemp,clay,green):
            mesh.materials.append(mat)
        for poly,slot in zip(mesh.polygons,slots+[1,0]):
            poly.material_index = slot
        node("RiceSack",bag,data=mesh)
        beam(bag,"Tie",(-w*.54,.10,.04),(-w*.45,.18,.04),.018,.018,hemp)
    receipt = node("ReceiptSocket",root,(.01,.305,.02))
    receipt.rotation_euler.z = .19


def scale(root):
    block(root,"ScaleBase",(0,.036,0),(.53,.072,.52),green,.012)
    block(root,"Case",(0,.23,-.04),(.37,.33,.30),green,.024)
    pin(root,"Bezel",(0,.233,.121),.163,.04,iron)
    pin(root,"Dial",(0,.233,.144),.15,.008,paper)
    for i in range(25):
        a = (i-12)*.205
        tick = block(root,"Tick",(.128*sin(a),.233+.128*cos(a),.149),
                     (.005,.023 if i%4==0 else .012,.002),iron,0)
        tick.rotation_euler.y = a
    needle = node("NeedlePivot",root,(0,.233,.153))
    block(needle,"Pointer",(0,.05,0),(.009,.126,.004),red,0)
    pin(needle,"Pin",(0,0,.004),.014,.009,bronze)
    pin(root,"SpringSeat",(0,.437,0),.058,.09,bronze,"y")
    tray = node("WeighPan",root,(0,.483,0))
    block(tray,"Plate",(0,0,0),(.61,.025,.54),iron)
    for s in (-1,1):
        block(tray,"Edge",(s*.299,.024,0),(.012,.048,.54),bronze,0)
        block(tray,"Lip",(0,.024,s*.264),(.59,.048,.012),bronze,0)


def table(root):
    block(root,"Tabletop",(0,.76,0),(.95,.05,.60),oak)
    for x in (-.4,.4):
        for z in (-.24,.24):
            block(root,"Leg",(x,.37,z),(.06,.74,.06),wet)
        block(root,"Crossbar",(x,.19,0),(.044,.055,.48),oak)
    block(root,"Stretcher",(0,.19,0),(.80,.044,.04),wet)
    pin(root,"Cup",(-.22,.83,-.12),.035,.09,iron,"y")
    pin(root,"Plate",(.2,.795,.1),.09,.02,paper,"y")
    node("LootTable",root,(0,.82,0))


def cabinet(root):
    block(root,"Cabinet",(0,.62,0),(.7,1.24,.42),wet)
    for y,h in ((.42,.34),(.95,.50)):
        block(root,"Drawer",(0,y,-.215),(.60,h,.015),oak)
        for x in (-.16,.16):
            pin(root,"Pull",(x,y,-.237),.019,.03,bronze)
    for i,mat in enumerate((red,green)):
        block(root,"Fold",(.12,1.27+.055*i,0),(.3-.04*i,.056,.28-.04*i),mat,.009)
    pin(root,"SmallJar",(-.16,1.29,.05),.05,.1,clay,"y")
    node("LootCabinet",root,(0,1.18,0))


def mat(root):
    block(root,"RushMat",(0,.025,0),(.85,.045,1.5),hemp,.009)
    for s in (-1,1):
        for i in range(3):
            block(root,"Selvedge",(s*(.36+.024*i),.048,0),(.012,.003,1.5),green,0)
    block(root,"Pillow",(0,.09,.55),(.45,.09,.30),clay,.041)
    block(root,"Blanket",(.10,.082,-.35),(.50,.07,.45),green,.017)
    for i in range(3):
        block(root,"Border",(.10,.117,-.49+i*.021),(.469,.002,.008),paper,0)


def kitchen(root):
    water = node("Water",root)
    jar(water)
    water.scale = (.22/.17,.22/.17,.52/.56)
    pin(root,"Lid",(0,.54,0),.16,.04,wet,"y")
    pin(root,"LidKnob",(0,.578,0),.032,.038,oak,"y")
    pin(root,"Pot",(-.45,.1,.10),.14,.2,iron,"y")
    pin(root,"PotLid",(-.45,.209,.10),.143,.019,bronze,"y")
    for i in range(3):
        pin(root,"Firewood",(.30,.028+i*.055,.28),.028,.50,oak,"x")


def check(stem):
    objects = bpy.context.scene.objects
    anchor, pos = {
        "rail":("Post.001",(1.9,.42,0)), "jar":("Foot",(0,.009,0)),
        "pier_lamp":("LightSocket",(0,1.95,0)), "rice":("ReceiptSocket",(.01,.305,.02)),
        "scale":("NeedlePivot",(0,.233,.153)), "table":("LootTable",(0,.82,0)),
        "cabinet":("LootCabinet",(0,1.18,0)), "mat":("Pillow",(0,.09,.55)),
        "kitchen":("Pot",(-.45,.1,.10))
    }[stem]
    assert (objects[anchor].matrix_world.translation-xyz(pos)).length<1e-5
    if stem=="rice":
        assert max((o.matrix_world@v.co).z for o in objects if o.type=="MESH"
                   for v in o.data.vertices)<.305
    if stem=="scale":
        assert objects["Pointer"].parent.name=="NeedlePivot"
        assert objects["Plate"].parent.name=="WeighPan"


AUTHORS = {f.__name__:f for f in (rail,jar,pier_lamp,rice,scale,table,cabinet,mat,kitchen)}


def log(message):
    with (HERE/"TTD.md").open("a",encoding="utf8") as stream:
        stream.write("\n- "+message+"\n")


if __name__ == "__main__":
    for stem in sys.argv[sys.argv.index("--")+1:]:
        author = AUTHORS[stem]
        master = HERE/"masters"/(stem+".blend")
        target = HERE/"exports"/(stem+".glb")
        for path in (master,target):
            path.parent.mkdir(exist_ok=True)
            if path.exists():
                raise FileExistsError(path)
        log(f"{stem} authoring using {author.__name__}()")
        bpy.ops.wm.read_factory_settings(use_empty=True)
        oak = surface("Teak",(.22,.103,.045),0,.8)
        wet = surface("Dark end grain",(.086,.036,.015),0,.9)
        hemp = surface("Reed",(.48,.305,.134),0,.96)
        iron = surface("Tin",(.087,.12,.112),.45)
        bronze = surface("Brass",(.37,.224,.08),.56)
        green = surface("Canal glaze",(.047,.16,.146),.12,.33)
        clay = surface("Burnt clay",(.296,.127,.054),0,.66)
        red = surface("Red lacquer",(.51,.039,.018),.1)
        paper = surface("Rice paper",(.81,.65,.356),0)
        author(node(stem))
        bpy.context.view_layer.update()
        bpy.ops.wm.save_as_mainfile(filepath=str(master))
        bpy.ops.export_scene.gltf(filepath=str(target),export_format="GLB")
        log(f"{stem} master saved, export staged. Inspect after fresh import.")
        direction = (.48,1 if stem=="cabinet" else -1,.89 if stem in ("mat","rice") else .38)
        capture(target,direction,HERE/(stem+".png"))
        check(stem)
        log(f"{stem} reimport anchor passed, triangles/primitives {stats(glb(target))}. Review {stem}.png.")
