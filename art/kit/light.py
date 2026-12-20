"""Offline pier options. Preserve post, needle and pan transforms."""
from pathlib import Path
from math import sin, cos, pi
import sys
import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0,str(HERE))
from build import capture, check, stats, glb, xyz, node, lathe
OUT = HERE/"alternatives"
OUT.mkdir(exist_ok=True)


def batch(objects,name):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.join()
    bpy.context.object.name = name


def rail():
    root = bpy.data.objects["rail"]
    rope = bpy.data.objects["Rope"].active_material
    for child in list(root.children):
        if child.name.startswith(("Rope","Lashing")):
            bpy.data.objects.remove(child,do_unlink=True)
    profile = [(.048,-.010,0)]
    for i in range(3):
        profile.extend([(.061,.022*i-.010,0),(.069,.022*i,0),(.061,.022*i+.010,0)])
    profile.append((.048,.054,0))
    for x,y in ((0,.75),(1.9,.69)):
        coil = lathe("Turn",8,profile,[rope])
        coil.parent = root
        coil.location = xyz((x,y,0))
    verts,faces = [],[]
    for i in range(9):
        t = i/8
        centre = xyz((1.9*t,.78-.06*t-.11*sin(pi*t),0))
        for j in range(6):
            a = pi*j/3
            verts.append(centre+Vector((0,.035*cos(a),.035*sin(a))))
            if i:
                k = (i-1)*6+j
                m = (i-1)*6+(j+1)%6
                faces.append((k,m,m+6,k+6))
    mesh = bpy.data.meshes.new("Sag")
    mesh.from_pydata(verts,[],faces)
    mesh.materials.append(rope)
    node("Span",root,data=mesh)
    batch([o for o in root.children if o.name.startswith(("Turn","Span"))],"BoundRope")
    batch([o for o in root.children if o.name.startswith("Boot")],"Footings")


def scale():
    root = bpy.data.objects["scale"]
    ticks = [o for o in root.children if o.name.startswith("Tick")]
    assert len(ticks)==25
    for tick in ticks:
        # The dial backs the markings. Only the front face is exposed.
        mat = tick.active_material
        x,y,z = [a/2 for a in tick.dimensions]
        m = bpy.data.meshes.new("Mark")
        m.from_pydata([(-x,-y,-z),(x,-y,-z),(x,-y,z),(-x,-y,z)],[],[(0,1,2,3)])
        m.materials.append(mat)
        tick.data = m
    batch([o for o in root.children if o.type=="MESH"],"ScaleHousing")
    tray = bpy.data.objects["WeighPan"]
    batch([o for o in tray.children if o.name!="Plate"],"TrayEdges")


def motion():
    needle = bpy.data.objects["NeedlePivot"]
    pointer = bpy.data.objects["Pointer"]
    plate = bpy.data.objects["Plate"]
    pan = bpy.data.objects["WeighPan"]
    fixed = bpy.data.objects["ScaleHousing"].matrix_world.copy()
    rest = pointer.matrix_world.translation.copy()
    height = plate.matrix_world.translation.z
    needle.rotation_mode = "XYZ"
    needle.rotation_euler.y = .75
    pan.location.z -= .006
    bpy.context.view_layer.update()
    assert (pointer.matrix_world.translation-rest).length>.03
    assert abs(plate.matrix_world.translation.z-height+.006)<1e-5
    assert fixed==bpy.data.objects["ScaleHousing"].matrix_world


for stem,make in (("rail",rail),("scale",scale)):
    source = HERE/"exports"/(stem+".glb")
    master = OUT/(stem+".blend")
    target = OUT/source.name
    if not master.exists() and not target.exists():
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=str(source))
        make()
        bpy.context.view_layer.update()
        bpy.ops.wm.save_as_mainfile(filepath=str(master))
        bpy.ops.export_scene.gltf(filepath=str(target),export_format="GLB")
    assert master.exists()
    capture(target,(.48,-1,.38),OUT/(stem+".png"))
    check(stem)
    if stem=="scale":
        motion()
    else:
        assert (bpy.data.objects["Post"].matrix_world.translation-xyz((0,.42,0))).length<1e-5
    old,new = stats(glb(source)),stats(glb(target))
    assert new[0]<min(old[0],800) and new[1]<old[1]
    print("LIGHT",stem,old,new)
