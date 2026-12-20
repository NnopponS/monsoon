"""Reduce repeated static dressing without merging the moving mechanisms."""
from pathlib import Path
from math import cos,sin,pi
import sys
import bpy
from mathutils.bvhtree import BVHTree

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0,str(HERE))
from pier import node, xyz, lathe, capture, check, stats, glb

OUT = HERE/"alternatives"
OUT.mkdir(exist_ok=True)


def replace(stem):
    prefix = "Chain" if stem=="sluice" else "Whipping"
    old = [o for o in bpy.context.scene.objects if o.name.split(".")[0]==prefix]
    assert len(old)==(14 if stem=="sluice" else 5)
    mat = old[0].active_material
    root = old[0].parent
    for obj in old:
        bpy.data.objects.remove(obj,do_unlink=True)
    if stem=="bell":
        profile = [(.069,-.005,0)]
        for i in range(5):
            profile.extend([(.074,.012*i-.005,0),(.080,.012*i,0),(.074,.012*i+.005,0)])
        profile.append((.069,.053,0))
        band = lathe("Whipping",12,profile,[mat])
        band.parent = root
        band.location = xyz((-.018,1.744,.016))
        return
    verts,faces = [],[]
    for link in range(14):
        base = len(verts)
        for i in range(10):
            a = 2*pi*i/10
            for j in range(4):
                b = 2*pi*j/4
                u = (.017+.0048*cos(b))*sin(a)
                v = (.031+.0048*cos(b))*cos(a)
                w = .0048*sin(b)
                x,z = (u,w) if link%2 else (-w,u)
                verts.append(xyz((-.18+x,.74-.052*link+v,.074+z)))
                k,l = base+i*4,base+((i+1)%10)*4
                faces.append((k+j,k+(j+1)%4,l+(j+1)%4,l+j))
    mesh = bpy.data.meshes.new("OvalLinks")
    mesh.from_pydata(verts,[],faces)
    mesh.materials.append(mat)
    node("Chain",root,data=mesh)


def tree(obj):
    m = obj.data
    return BVHTree.FromPolygons([obj.matrix_world@v.co for v in m.vertices],
                                [tuple(f.vertices) for f in m.polygons])


def sweep(stem):
    objects = bpy.context.scene.objects
    if stem=="bell":
        joint,part,axis = "SwingingCastBell","FlaredBronzeShell","y"
        fixed = ("Timber","Brace","TenonedArm")
        limit = .25
    else:
        joint,part,axis = "Windlass","Rim","x"
        fixed = ("Post","Post.001","Bearing","Bearing.001")
        limit = pi
    pivot = objects[joint]
    pivot.rotation_mode = "XYZ"
    fences = [tree(objects[name]) for name in fixed]
    for i in range(-12,13):
        setattr(pivot.rotation_euler,axis,limit*i/12)
        bpy.context.view_layer.update()
        moving = tree(objects[part])
        for name,fence in zip(fixed,fences):
            assert not moving.overlap(fence),(stem,i,name)
    setattr(pivot.rotation_euler,axis,0)
    bpy.context.view_layer.update()
    check(stem)


for name in ("sluice","bell"):
    src = HERE/"exports"/(name+".glb")
    dst = OUT/src.name
    master = dst.with_suffix(".blend")
    if not dst.exists() and not master.exists():
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=str(src))
        replace(name)
        bpy.ops.wm.save_as_mainfile(filepath=str(master))
        bpy.ops.export_scene.gltf(filepath=str(dst),export_format="GLB")
    assert master.exists()
    capture(dst,(.72,-1,.34) if name=="sluice" else (-.46,-1,.09),OUT/(name+".png"))
    sweep(name)
    print("MOTION",name,stats(glb(src)),stats(glb(dst)),flush=True)
