"""Project room geometry and compare mattress contact without launching the game."""
from pathlib import Path
import sys
from math import tan, radians
from mathutils import Vector, Quaternion
from mathutils.bvhtree import BVHTree

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0,str(HERE))
from room_audit import load, bpy


def surface(obj, name):
    vertices = [obj.matrix_world @ v.co for v in obj.data.vertices]
    faces = [tuple(f.vertices) for f in obj.data.polygons if obj.data.materials[f.material_index].name == name]
    return BVHTree.FromPolygons(vertices, faces), [vertices[i] for f in faces for i in f]


def frame(points, camera, target, angle, pitch, ratio):
    rotation = (Vector(target)-Vector(camera)).to_track_quat("-Z","Y") @ Quaternion((1,0,0),pitch)
    view = [rotation.inverted() @ (p-Vector(camera)) for p in points]
    assert all(p.z < 0 for p in view)
    for i, factor in enumerate((ratio,1)):
        coords = [p[i]/(-p.z*tan(radians(angle/2))*factor) for p in view]
        print("FRAME", ratio,i,round(min(coords),3),round(max(coords),3))


for folder in ["exports","alternatives"]:
    load(HERE/folder/"room_set.glb")
    obj = bpy.data.objects["room_set"]
    linen, points = surface(obj,"linen")
    bed,_ = surface(obj,"sage")
    for ratio in (16/9,9/16):
        frame(points,(-.755,-1.47,1.51),(-.34,-.07,.79),38,-.045,ratio)
    gaps = []
    for x in range(1060,1561,10):
        for y in range(-80,231,10):
            p = linen.ray_cast((x/1000,y/1000,.35),(0,0,1))[0]
            b = bed.ray_cast((x/1000,y/1000,.6),(0,0,-1))[0]
            assert p and b
            gaps.append(round((p.z-b.z)*1000,3))
    print("BED",folder,len(gaps), min(gaps),max(gaps),sum(g<=0 for g in gaps))
