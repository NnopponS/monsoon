"""Review body-space accessories. Trial by default. Pass -- stage to save new pairs."""
from pathlib import Path
import json
import sys
import tempfile
import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0,str(HERE.parent/"hardware"))
from pier import node, surface, block, beam, lathe, glb, stats
from compare import render_scene

FIT = json.loads((HERE/"fit.json").read_text())
STEMS = ("headwrap","field_hat","work_cap","carry_basket")


def make(stem,refit=False):
    root = node(stem)
    indigo = surface("FadedIndigo",(.034,.10,.126),0,.92)
    stripe = surface("UndyedCotton",(.63,.46,.255),0,.87)
    red = surface("Lac",(.32,.061,.029),0,.82)
    cane = surface("SplitCane",(.45,.236,.079),0,.75)
    dark = surface("RattanBinding",(.123,.057,.021),0,.9)
    if stem == "headwrap":
        profile = [(.098,-.026,0),(.111,-.021,0),(.114,-.012,1),(.114,-.008,0),
                   (.112,-.002,0),(.115,.002,0),(.108,.019,1),(.094,.021,0)]
        obj = lathe("TwistedCloth",20,profile,[red,stripe])
        obj.rotation_euler.y = .08
        block(root,"Knot",(-.098,.009,-.054),(.044,.042,.044),red,.011)
        tail = block(root,"Tuck",(-.097,-.024,-.058),(.028,.066,.038),red,.006)
        tail.rotation_euler.y = -.19
    elif stem == "field_hat":
        profile = [(.107,-.002,1),(.183,-.019,1),(.184,-.013,0),(.116,.021,1),
                   (.112,.037,0),(.047,.097,0),(.014,.109,1),(.001,.109,1),
                   (.001,.103,0),(.043,.091,0),(.106,.031,0)]
        obj = lathe("ReedShade",24,profile,[cane,dark])
    elif stem == "work_cap":
        profile = [(.097,-.009,0),(.107,-.01,1),(.113,.006,0),(.111,.039,0),
                   (.077,.078,0),(.025,.089,1),(.001,.089,1),(.001,.084,0),
                   (.074,.073,0),(.105,.035,0)]
        obj = lathe("CottonCrown",20,profile,[indigo,red])
        bill = block(root,"Peak",(0,-.002,-.116),(.165,.012,.087),indigo,.005)
        bill.rotation_euler.x = -.11
    else:
        profile = [(.001,-.10,1),(.1,-.10,1),(.103,-.086,0),(.131,.062,1),
                   (.133,.071,0),(.14,.09,1),(.14,.1,1),(.13,.1,0),(.094,-.089,0),(.001,-.089,1)]
        obj = lathe("TaperedWeave",14,profile,[cane,dark])
        # Two front ties join at the chest. The doubled cord loops around the arm.
        path = [(.131,.094,0),(-.022,.257,.044),(-.084,.345,.112),
                (-.089,.383,.203),(-.078,.375,.292),(-.002,.302,.375),
                (.070,.184,.303),(.131,.094,0)]
        if refit:
            path = [(.131,.094,0),(-.013,.23,.071),(-.05,.362,.167),
                    (-.060,.409,.261),(-.041,.402,.391),(.033,.344,.451),
                    (.140,.250,.432),(.155,.134,.206),(.131,.094,0)]
        beam(root,"InnerTie",(-.131,.094,0),path[1],.012,.012,dark)
        for i,(a,b) in enumerate(zip(path,path[1:])):
            beam(root,"Sling%02d"%i,a,b,.012,.012,dark)
        bpy.ops.object.select_all(action="DESELECT")
        for piece in root.children:
            piece.select_set(True)
        bpy.context.view_layer.objects.active = bpy.data.objects["InnerTie"]
        bpy.ops.object.join()
        bpy.context.object.name = "BoundSling"
    obj.parent = root


def overlay(body,stem,path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(HERE.parent/"people"/"exports"/(body+".glb")))
    rig, = [o for o in bpy.context.scene.objects if o.type=="ARMATURE"]
    action = bpy.data.actions["Walk"]
    rig.animation_data.use_nla = False
    rig.animation_data.action = action
    rig.animation_data.action_slot = action.slots[0]
    bpy.context.scene.frame_set(round(sum(action.frame_range)/2))
    bpy.ops.import_scene.gltf(filepath=str(path))
    root = bpy.data.objects[stem]
    fit = FIT[body]
    centre = lambda key: sum(fit[key])/2
    if stem == "carry_basket":
        # Keep the original height on player. Lift by shoulder growth on villager_b.
        ratio = centre("top")/1.76971
        root.location = (.2,.275,1.08*ratio)
        root.scale.z = ratio
        frame = Vector((.04,0,1.255)),1.05
    else:
        half = lambda a,b: (fit[b][1]-fit[a][0])/2
        x = centre("x")+(centre("left")+centre("right"))/2
        y = centre("y")+(centre("back")+centre("front"))/2
        z = centre("top")
        root.location = (x,y,z-(.063 if stem=="headwrap" else .054))
        root.scale = (half("left","right")/.097,half("back","front")/.098,1)
        frame = Vector((x,y,z-.073)),.51
    render_scene((.42,1,.19),HERE/(body+"-"+stem+".png"),frame)


def run(folder,stage):
    for i,stem in enumerate(STEMS):
        if "basket-only" in sys.argv and i<3:
            continue
        path = folder/(stem+".glb")
        master = HERE/"masters"/(stem+".blend")
        if stage and (master.exists() or path.exists()):
            raise FileExistsError(stem)
        bpy.ops.wm.read_factory_settings(use_empty=True)
        make(stem)
        if stage:
            bpy.ops.wm.save_as_mainfile(filepath=str(master))
        bpy.ops.export_scene.gltf(filepath=str(path),export_format="GLB")
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=str(path))
        root = bpy.data.objects[stem]
        assert root.location.length < .0001 and root.children
        assert all(o.parent == root for o in bpy.context.scene.objects if o.type=="MESH")
        print("GEAR",stem,stats(glb(path)),flush=True)
        for j,body in enumerate(FIT):
            if i<3 or j%2==0:
                overlay(body,stem,path)


if __name__=="__main__":
    if sys.argv[-2:]==["--","stage"]:
        run(HERE/"exports",True)
    else:
        with tempfile.TemporaryDirectory() as tmp:
            run(Path(tmp),False)
