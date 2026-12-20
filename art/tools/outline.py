"""Check pillow outline support at one-degree intervals in three views."""
from math import radians, sin, cos
from mathutils import Vector
from pathlib import Path
import sys

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0,str(HERE))
from room_audit import load, pieces, bpy


def vertices(folder):
    load(HERE/folder/"room_set.glb")
    points, = [p for name,p,_,_ in pieces(bpy.data.objects["room_set"]) if name=="linen"]
    return list(points.values())


before = vertices("exports")
after = vertices("alternatives")
for direction in [(-.6,-1,.53),(0,-1,0),(0,0,1)]:
    rotation = (-Vector(direction)).to_track_quat("-Z","Y")
    errors = []
    for angle in range(360):
        axis = rotation @ Vector((cos(radians(angle)),sin(radians(angle)),0))
        a,b = [max(p.dot(axis) for p in points) for points in (before,after)]
        errors.append(abs(a-b)*1000)
    print("OUTLINE", direction, max(errors), "mm")
