"""Measure connected pieces in world metres without welding UV seams or split normals."""
from collections import defaultdict
from math import hypot
import bpy
from mathutils import Vector


def pieces(obj):
    mesh = obj.data
    index = defaultdict(list)
    for v in mesh.vertices:
        index[tuple(round(c,6) for c in v.co)].append(v.index)
    neighbours = [set() for _ in mesh.vertices]
    for group in index.values():
        for i in group:
            neighbours[i].add(group[0])
            neighbours[group[0]].add(i)
    for e in mesh.edges:
        i,j = e.vertices
        neighbours[i].add(j)
        neighbours[j].add(i)
    materials = {v:mesh.materials[p.material_index].name for p in mesh.polygons for v in p.vertices}
    remaining = set(range(len(neighbours)))
    while remaining:
        start = remaining.pop()
        current = {start}
        todo = [start]
        while todo:
            new = neighbours[todo.pop()] & remaining
            remaining.difference_update(new)
            current.update(new)
            todo.extend(new)
        points = {i:obj.matrix_world @ mesh.vertices[i].co for i in current}
        low = Vector(map(min,zip(*points.values())))
        high = Vector(map(max,zip(*points.values())))
        yield materials[start], points, low, high


def chilis():
    obj = bpy.data.objects["line"]
    inverse = obj.matrix_world.inverted()
    for name,points,lo,hi in pieces(obj):
        if not name.startswith("chili"):
            continue
        # Seat the narrow stem in the actual 4 mm string, then fan the free end.
        top = [p for p in points.values() if p.z>hi.z-.008]
        centre = sum(top,Vector())/len(top)
        side = 1 if hi.x+lo.x>0 else -1
        for i,p in points.items():
            t = (hi.z-p.z)/(hi.z-lo.z)
            p.x += side*.003*t*t-centre.x*(1-t)
            p.y -= centre.y*(1-t)
            obj.data.vertices[i].co = inverse@p
    obj.data.update()


def driedfish():
    obj = bpy.data.objects["line"]
    inverse = obj.matrix_world.inverted()
    for name,points,lo,hi in pieces(obj):
        if name != "fishdark" or hi.z-lo.z>.02:
            continue
        # Four flat tail blanks below the four independently hung fish bodies.
        cx = (lo.x+hi.x)/2
        for i,p in points.items():
            t = (hi.z-p.z)/(hi.z-lo.z)
            p.x = cx+(p.x-cx)*(.35+.65*t)
            obj.data.vertices[i].co = inverse@p
    obj.data.update()


def herbs():
    obj = bpy.data.objects["stalk"]
    inverse = obj.matrix_world.inverted()
    leaves = sorted((part for part in pieces(obj) if part[0]=="kaffir"),
                    key=lambda part:part[2].x)
    for rank,(_,points,lo,hi) in enumerate(leaves):
        for i,p in points.items():
            t = max(0,(p.z-.046)/(hi.z-.046))
            p.x += (rank-1.5)*.008*t*t
            p.y += (.004 if rank%2 else -.005)*t*t
            p.z -= (.009,.002,.004,.013)[rank]*t*t
            obj.data.vertices[i].co = inverse@p
    obj.data.update()


def verify(stem):
    obj = bpy.data.objects["stalk" if stem=="herbs" else "line"]
    parts = list(pieces(obj))
    if stem=="chilis":
        pods = [part for part in parts if part[0].startswith("chili")]
        assert len(pods)==7
        for _,points,lo,hi in pods:
            top = [p for p in points.values() if p.z>hi.z-.008]
            centre = sum(top,Vector())/len(top)
            assert hypot(centre.x,centre.y)<.002 and -.01<=centre.z<=.27, centre
    elif stem=="driedfish":
        tails = [p for p in parts if p[0]=="fishdark" and p[3].z-p[2].z<.02]
        bodies = [p for p in parts if p[0]!="twine" and p[3].z-p[2].z>.05]
        assert len(tails)==len(bodies)==4
        for _,points,lo,hi in tails:
            width = [p.x for p in points.values() if p.z>hi.z-.002]
            assert max(width)-min(width)<.012 and hi.x-lo.x>.023
            assert any(b.z-a.z>.05 and b.y-a.y>.009 and a.z<hi.z<a.z+.012
                       and abs(a.x+b.x-lo.x-hi.x)<.002 for _,_,a,b in bodies)
    elif stem=="herbs":
        leaves = [p for p in parts if p[0]=="kaffir"]
        assert len(leaves)==4 and max(p[3].x for p in leaves)-min(p[2].x for p in leaves)>.048
        stalks = [p for p in parts if p[0]=="lemongrass"]
        assert len(stalks)==7
        for _,points,lo,hi in stalks:
            a = [p for p in points.values() if p.z<.02]
            b = [p for p in points.values() if p.z>.1]
            bottom,top = sum(a,Vector())/len(a),sum(b,Vector())/len(b)
            tied = bottom.lerp(top,(.035-bottom.z)/(top.z-bottom.z))
            assert hypot(tied.x,tied.y)<.012

