from pathlib import Path
from collections import Counter
import sys
HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode=True
sys.path.insert(0,str(HERE))
from room_audit import load, pieces, bpy
load(HERE/"exports/room_set.glb")
obj=bpy.data.objects["room_set"]
points, = [p for m,p,l,h in pieces(obj) if m=="cord" and h.z<1]
coords={i:tuple(round(x*1000,3) for x in p) for i,p in points.items()}
edges=Counter()
for f in obj.data.polygons:
    if f.vertices[0] in points:
        for a,b in f.edge_keys:
            edges[tuple(sorted((coords[a],coords[b])))] += 1
from mathutils import Vector, Quaternion
from math import tan,radians
from statistics import median
degree=Counter(v for e in edges for v in e)
assert Counter(degree.values()) == {5:1632,12:135,6:2}
centres = [Vector(v)*.001 for v,n in degree.items() if n>=6]
print("ENDPOINTS mm",[v for v,n in degree.items() if n==6])
radii = [(Vector(a)-Vector(b)).length for a,b in edges if max(degree[a],degree[b])>=6]
print("RADII mm",min(radii),max(radii))
for width,height in [(1920,1080),(390,844)]:
    camera = Vector((-.003,-.011,1.087))
    aim = Vector((.061,.239,.84))
    if width/height < .64:
        camera = aim+(camera-aim)*min(1.76,.67/max(.24,width/height))
    rotation = (aim-camera).to_track_quat("-Z","Y") @ Quaternion((1,0,0),-.07)
    focal = height/(2*tan(radians(17)))
    visible = []
    for v in centres:
        x,y,z = rotation.inverted() @ (v-camera)
        if abs(x*focal/z)<width/2 and abs(y*focal/z)<height/2:
            visible.append(-.002*median(radii)*focal/z)
    print("WIDTH",width,len(visible), (min(visible),max(visible)) if visible else None)
uv = obj.data.uv_layers.active
print("UV",len({tuple(uv.data[i].uv) for f in obj.data.polygons if f.vertices[0] in points for i in f.loop_indices}))
caps = [f for f in obj.data.polygons if f.vertices[0] in points and any(degree[coords[i]]>=6 for i in f.vertices)]
print("CAPS", len(caps),Counter(tuple(uv.data[i].uv) for f in caps for i in f.loop_indices))
print("NODES", [n.type for n in obj.data.materials["cord"].node_tree.nodes])
# A centre fan can only be replaced without UV drift if its map is continuous.
by_corner = {}
for f in caps:
    for i in f.loop_indices:
        v = coords[obj.data.loops[i].vertex_index]
        if degree[v]==5:
            by_corner.setdefault(v,set()).add(tuple(uv.data[i].uv))
print("SEAMS",sum(len(u)>1 for u in by_corner.values()),len(by_corner))

# Test whether deleting all internal caps would expose visible geometry.
from mathutils.bvhtree import BVHTree
tree = BVHTree.FromPolygons([obj.matrix_world @ v.co for v in obj.data.vertices],
                           [f.vertices[:] for f in obj.data.polygons])
camera = Vector((-.003,-.011,1.087))
visible = []
for f in caps:
    if any(degree[coords[i]]==6 for i in f.vertices):
        continue
    centre = obj.matrix_world @ f.center
    if tree.ray_cast(camera,centre-camera)[2]==f.index:
        visible.append(f.index)
print("EXPOSED",len(visible),"of",len(caps)-12)
