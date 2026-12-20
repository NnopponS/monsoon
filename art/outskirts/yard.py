"""Fit independent schoolyard pieces on the staged hall in local metres."""
from pathlib import Path
from math import atan2, hypot
import sys
import bpy
from mathutils.bvhtree import BVHTree

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0,str(HERE.parent/"hardware"))
from pier import node, surface, block, beam, pin, xyz, glb, stats
from compare import render_scene


def braces(root):
    for side in (-1,1):
        z = side*.124
        plank = block(root,"Strut",(0,.45,z),(hypot(1.64,.64)+.09,.082,.048),oak,.003)
        plank.rotation_euler.y = -side*atan2(.64,1.64)
        for end in (-1,1):
            pin(root,"Head",(end*.82,.45+side*end*.32,side*.153),.023,.012,iron)


def noticeboard(root):
    for side in (-1,1):
        block(root,"Leg",(.4*side,.55,0),(.074,1.1,.078),oak)
        block(root,"Boot",(.4*side,.105,0),(.081,.21,.084),iron)
        block(root,"Bezel",(.415*side,.78,.078),(.067,.60,.044),oak)
    block(root,"Cork",(0,.78,.058),(.9,.60,.04),reed)
    for y in (.505,1.055):
        block(root,"Frame",(0,y,.087),(.9,.051,.029),oak)
    block(root,"Drip",(0,1.1,.042),(.97,.04,.19),iron).rotation_euler.x = .19
    for i,(x,y,w,h) in enumerate(((-.17,.80,.20,.28),(.13,.76,.16,.22))):
        block(root,"Slip",(x,y,.081),(w,h,.005),paper,.001).rotation_euler.y = .05-.13*i
        pin(root,"Tack",(x,y+h*.38,.086),.009,.007,red)


def yard_ball(root):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=10,radius=.09)
    obj = bpy.context.object
    obj.parent = root
    obj.name = "Rubber"
    obj.data.materials.append(red)
    obj.data.materials.append(oak)
    obj.data.materials.append(reed)
    for v in obj.data.vertices:
        v.co.z = max(-.085,v.co.z)+.085
    for f in obj.data.polygons:
        x,y,z = f.center
        f.material_index = 2 if .084<z<.11 else (1 if x*y<0 else 0)


def bunting(root):
    def cord(t):
        return (t*1.64,.16*(2*t-1)**2,0)
    for i in range(8):
        beam(root,"String",cord(i/8),cord((i+1)/8),.005,.005,reed)
    for i in range(3):
        t = (i+1)/4
        x,y,z = cord(t)
        mesh = bpy.data.meshes.new("Hem")
        mesh.from_pydata([xyz(p) for p in (cord(t-.055),cord(t),cord(t+.055),
                         (x+.043,y-.229,.065),(x,y-.082,.032))],[],
                         [(0,4,1),(1,4,2),(0,3,4),(4,3,2)])
        mesh.materials.append(paper if i==1 else red)
        node("Pennant",root,data=mesh)
    for x in (0,1.64):
        beam(root,"Hanger",(x,.16,0),(x,.475,-.15),.012,.012,iron)


locations = {"braces":[(x,0,2.1) for x in (-3.28,-1.64,1.64,3.28)],
             "noticeboard":[(-2.7,0,3.1)],"yard_ball":[(1.8,0,3.6)],
             "bunting":[(2.46,3.03+.596*.25/.74-.475,2.92)]}
for make in (braces,noticeboard,yard_ball,bunting):
    stem = make.__name__
    target = HERE/"exports"/(stem+".glb")
    master = HERE/"masters"/(stem+".blend")
    if master.exists() and target.exists():
        continue
    if master.exists() or target.exists():
        raise FileExistsError("Partial pair "+stem)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    oak = surface("Teak",(.215,.108,.053),0,.83)
    reed = surface("Buff",(.423,.249,.115),0,.86)
    iron = surface("Oxide",(.069,.092,.086),.49,.72)
    red = surface("FadedRed",(.362,.066,.033),0,.81)
    paper = surface("Newsprint",(.596,.482,.317),0,.87)
    root = node(stem)
    make(root)
    bpy.ops.object.select_all(action="DESELECT")
    for child in root.children:
        child.select_set(True)
    bpy.context.view_layer.objects.active = root.children[0]
    if len(root.children)>1:
        bpy.ops.object.join()
    bpy.context.object.name = stem+"_mesh"
    bpy.ops.wm.save_as_mainfile(filepath=str(master))
    bpy.ops.export_scene.gltf(filepath=str(target),export_format="GLB")
    with (HERE/"TTD.md").open("a",encoding="utf8") as log:
        log.write(f"\nO18c {stem} staged at {stats(glb(target))} triangles/primitives. Composite pending.\n")

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
bpy.ops.import_scene.gltf(filepath=str(HERE.parent/"places/exports/school.glb"))
for stem,offsets in locations.items():
    for pos in offsets:
        old = set(scene.objects)
        bpy.ops.import_scene.gltf(filepath=str(HERE/"exports"/(stem+".glb")))
        root, = [o for o in set(scene.objects)-old if not o.parent]
        assert root.location.length<.0001 and len(root.children)==1
        root.location = xyz(pos)
        bpy.context.view_layer.update()
        mesh = root.children[0]
        points = [mesh.matrix_world@v.co for v in mesh.data.vertices]
        if stem in ("yard_ball","noticeboard"):
            assert abs(min(p.z for p in points))<.0001
        if stem=="braces":
            assert min(p.z for p in points)>0 and max(p.z for p in points)<.90
            for end in (-1,1):
                x = abs(pos[0]+end*.82)
                assert min(abs(x-pier) for pier in (.82,2.46,4.1))<.001
        if stem=="bunting":
            support = bpy.data.objects["October joinery and wear"]
            tree = BVHTree.FromObject(support,bpy.context.evaluated_depsgraph_get())
            for x in (0,1.64):
                end = root.matrix_world@xyz((x,.475,-.15))
                local = support.matrix_world.inverted()@end
                _,_,_,gap = tree.find_nearest(local)
                print("HANGER",x,gap)
                assert gap<.070
                assert min((v-end).length for v in points)<.013
        print("YARD",stem,pos)
for name,pos in [("school_plate",(0,3.55,2.60)),("school_poster",(-2.60,1.54,2.53))]:
    bpy.ops.import_scene.gltf(filepath=str(HERE/"exports"/(name+".glb")))
    bpy.data.objects[name].location = xyz(pos)
render_scene((.12,-1,.09),HERE/"yard.png",(xyz((0,1.84,2.55)),9.6))
