"""Test the staged recorder against cloth in Blender coordinates. All lengths in metres unless marked."""
from pathlib import Path
import sys
sys.dont_write_bytecode=True
HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE))
from room_audit import load,measure,bpy,pieces
load(HERE/"exports/woven_cloth.glb")
rows=measure()
print("COUNT",len(rows))
for r in rows[:5]:
    print("PART",r)
from mathutils.bvhtree import BVHTree
from mathutils import Matrix,Vector
from math import radians

def tree(obj, transform):
    return BVHTree.FromPolygons([transform @ obj.matrix_world @ v.co for v in obj.data.vertices],
                                [f.vertices[:] for f in obj.data.polygons])

cloth = bpy.data.objects["woven_cloth"]
trim = bpy.data.objects["Twisted warp knots"]
offset = Matrix.Translation((.35,0,0))
fabric = tree(cloth,offset)
fringe = tree(trim,offset)
groups = sorted([(l.x,len(p),p) for _,p,l,h in pieces(trim)])
hits = {trim.data.polygons[j].vertices[0] for i,j in fabric.overlap(fringe)}
print("HITS", sum(bool(set(p)&hits) for x,n,p in groups), len(groups))
assert len(groups)==66 and all(set(p)&hits for _,_,p in groups)
load(HERE.parents[1]/"assets/ch1_p00/woven_cloth.glb")
original = tree(next(o for o in bpy.context.scene.objects if o.type=="MESH"),offset)
for variant in ("source","exports","alternatives"):
    load((HERE if variant!="source" else HERE.parents[1]/"assets/models") / ("weapons" if variant=="source" else variant) / "reel_recorder.glb")
    meshes = []
    pose = Matrix.Translation((.32,-.01,.840)) @ Matrix.Rotation(radians(3),4,"Z") @ Matrix.Rotation(-1.570796,4,"X")
    for ob in bpy.context.scene.objects:
        if ob.type!="MESH":
            continue
        meshes.append(ob)
        collisions = fabric.overlap(tree(ob,pose))
        low = min((pose @ ob.matrix_world @ v.co).z for v in ob.data.vertices)
        if collisions:
            print("CONTACT",variant,ob.name,round(low*1000,2),len(collisions))


    print("TOTAL",variant, [sum(len(surface.overlap(tree(ob,pose))) for ob in meshes) for surface in (original,fabric,fringe)])
    for step in range(81):
        test = Matrix.Translation((0,0,step*.00025)) @ pose
        if not any(fabric.overlap(tree(ob,test)) for ob in meshes):
            print("CLEAR",variant,step*.25)
            break

    if variant=="alternatives":
        from math import cos,pi
        for lift in (0,8,9,10,12):
            contacts = []
            for frame in range(31):
                t = frame/30
                origin = Vector((.32,-.01,.791+lift*.001))+Vector((.035,-.24,.26))*(.5-.5*cos(pi*t))
                moving = (Matrix.Translation(origin) @ Matrix.Rotation(radians(3),4,"Z")
                          @ Matrix.Rotation(-.32*t,4,"X") @ Matrix.Translation((0,0,.049))
                          @ Matrix.Rotation(-1.570796,4,"X"))
                if origin.z-.2 > .802:
                    continue
                total = sum(len(fabric.overlap(tree(ob,moving))) for ob in meshes)
                if total:
                    contacts.append((frame,total))
            print("PICKUP",lift,contacts)
samples = []
for ob in meshes:
    if min((pose @ ob.matrix_world @ v.co).z for v in ob.data.vertices) > .797:
        continue
    guard = tree(ob,Matrix.Translation((0,0,.008)) @ pose)
    verts = [pose @ ob.matrix_world @ v.co for v in ob.data.vertices]
    gaps = []
    for x in range(int(min(v.x for v in verts)*1000),int(max(v.x for v in verts)*1000)+1):
        for y in range(int(min(v.y for v in verts)*1000),int(max(v.y for v in verts)*1000)+1):
            a = guard.ray_cast((x*.001,y*.001,.7),(0,0,1))[0]
            b = fabric.ray_cast((x*.001,y*.001,.95),(0,0,-1))[0]
            if a and b:
                gaps.append((round((a.z-b.z)*1000,3),x,y))
    samples.extend(gaps)
    print("GUARD",ob.name,len(gaps),min(gaps),max(gaps),sum(d<=.25 for d,x,y in gaps))

import numpy as np
d,x,y = np.array(samples).T
x,y = x-320,y+10
a,b = 0,0
for scale in (.01,.001,.0001):
    height,a,b = min((np.max(8-d-u*x-v*y),u,v)
                     for u in a+np.arange(-8,9)*scale for v in b+np.arange(-8,9)*scale)
# Empirical slope adjustments from the transformed guard contact recheck.
a -= .0023
b -= .0089
print("FIT",float(height),float(a),float(b))
pivot = Vector((.32,-.01,.791))
tilt = Vector((0,0,1)).rotation_difference(Vector((-a,-b,1)).normalized()).to_matrix().to_4x4()
for extra in range(21):
    elevation = height+.08+extra*.1
    fitted = Matrix.Translation(pivot+Vector((0,0,elevation*.001))) @ tilt @ Matrix.Translation(-pivot) @ pose
    hits = [ob.name for ob in meshes if fabric.overlap(tree(ob,fitted))]
    if extra==0 or not hits:
        print("FITTEST",float(elevation),hits)
    if not hits:
        break

from mathutils.geometry import convex_hull_2d
assert not hits and abs(elevation-4.6414)<.001
support = []
guards = set()
for ob in meshes:
    if min((pose @ ob.matrix_world @ v.co).z for v in ob.data.vertices) > .797:
        continue
    surface = tree(ob,fitted)
    nearby = []
    closest = []
    for xx,yy in set((xx,yy) for _,xx,yy in samples):
        p = surface.ray_cast((xx*.001,yy*.001,.7),(0,0,1))[0]
        if p is None:
            continue
        q = fabric.ray_cast((xx*.001,yy*.001,.95),(0,0,-1))[0]
        gap = (p.z-q.z)*1000
        closest.append((gap,xx-320,yy+10))
        if gap <= .25:
            nearby.append(Vector((xx-320,yy+10)))
    if closest: print("MIN",ob.name,min(closest))
    if nearby:
        print("RANGE",ob.name, min(p.x for p in nearby),max(p.x for p in nearby),min(p.y for p in nearby),max(p.y for p in nearby))
        print("NEAR",ob.name,len(nearby))
        support.extend(nearby)
        if ob.name.startswith("Service frame side guard"):
            guards.add(ob.name)
hull = [support[i] for i in convex_hull_2d(support)]
cross = [p.cross(q) for p,q in zip(hull,hull[1:]+hull[:1])]
assert len(guards)==2 and len(hull)>=3 and (min(cross)>0 or max(cross)<0)
print("SUPPORT",len(guards),len(hull))
for frame in range(121):
    t = frame/120
    origin = pivot + Vector((0,0,elevation*.001))+Vector((.035,-.24,.26))*(.5-.5*cos(pi*t))
    moving = (Matrix.Translation(origin) @ tilt @ Matrix.Rotation(radians(3),4,"Z")
              @ Matrix.Rotation(-.32*t,4,"X") @ Matrix.Translation((0,0,.049))
              @ Matrix.Rotation(-1.570796,4,"X"))
    total = sum(len(s.overlap(surface)) for surface in (tree(ob,moving) for ob in meshes) for s in (fabric,fringe))
    assert not total, (frame,total)
print("PICKUP PASS",frame+1)

