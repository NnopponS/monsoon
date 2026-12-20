"""Bridge scattered canopy islands to the nearest supported branch in world metres."""
from math import tau, sin, cos
import bpy
import bmesh
from mathutils import Vector


def centre(obj):
    points = [obj.matrix_world@v.co for v in obj.data.vertices]
    return sum(points,Vector())/len(points)


def stem_segments():
    segments = []
    for obj in bpy.context.scene.objects:
        if obj.type!="MESH" or not obj.active_material.name.startswith("bark"):
            continue
        points = [obj.matrix_world@v.co for v in obj.data.vertices]
        axis = obj.matrix_world.to_3x3()@Vector((0,0,1))
        axis.normalize()
        c = centre(obj)
        ends = [(p-c).dot(axis) for p in points]
        segments.append((c+min(ends)*axis,c+max(ends)*axis))
    return segments


def project(p, segment):
    a,b = segment
    axis = b-a
    return a+axis*min(1,max(0,(p-a).dot(axis)/max(axis.length_squared,1e-9)))


def connect():
    leaves = [o for o in bpy.context.scene.objects
              if o.type=="MESH" and o.active_material.name.startswith("leaf")]
    # Attach new twigs to the bark mesh, preserving all node names and materials.
    host = bpy.data.objects["Cone"]
    inv = host.matrix_world.inverted()
    segments = stem_segments()
    pending = [centre(o) for o in leaves]
    bm = bmesh.new()
    bm.from_mesh(host.data)
    while pending:
        d,p,q = min(((p-q).length,p,q) for p in pending
                    for q in [min((project(p,s) for s in segments),key=lambda q:(q-p).length)])
        pending.remove(p)
        if d<.004:
            continue
        axis = (p-q).normalized()
        u = axis.orthogonal().normalized()
        v = axis.cross(u)
        a,b = [],[]
        for i in range(4):
            r = u*cos(i*tau/4)+v*sin(i*tau/4)
            a.append(bm.verts.new(inv@(q+r*min(.042,.018+d*.012))))
            b.append(bm.verts.new(inv@(p+r*.011)))
        for i in range(4):
            bm.faces.new((a[i-1],a[i],b[i],b[i-1]))
        segments.append((q,p))
    bm.normal_update()
    bm.to_mesh(host.data)
    bm.free()
    host.data.update()
    return len(leaves)


def verify_support():
    # Identify twig tips independently after reimport by their distance from
    # each leaf centre. Distant unsupported clumps have no bark vertex nearby.
    bark = [obj.matrix_world@v.co for obj in bpy.context.scene.objects
            if obj.type=="MESH" and obj.active_material.name.startswith("bark")
            for v in obj.data.vertices]
    leaves = [centre(obj) for obj in bpy.context.scene.objects
              if obj.type=="MESH" and obj.active_material.name.startswith("leaf")]
    assert leaves and bark
    gaps = [min((p-q).length for q in bark) for p in leaves]
    assert max(gaps)<.15, max(gaps)
    return max(gaps)

def broadleaf(variant):
    # Refit each clump about its actual centre. Origins in the GLBs are zero.
    palette = [(.044,.10,.047),(.09,.184,.076),(.195,.29,.109)]
    for mat in bpy.data.materials:
        if mat.name.startswith("leaf"):
            index = int(mat.name[-1])-1
            shader = mat.node_tree.nodes.get("Principled BSDF")
            shader.inputs["Base Color"].default_value=(*palette[index],1)
    for obj in bpy.context.scene.objects:
        if obj.type!="MESH" or not obj.active_material.name.startswith("leaf"):
            continue
        c=centre(obj)
        radius=(c.x*c.x+c.y*c.y)**.5
        zscale = (.87,.78,.9)[variant]
        width = (1.23,1.1,1.32)[variant]
        if variant==1 and c.x>0 and c.y<0:
            width=.86
        offset=Vector((.24 if variant==2 and c.z>4.3 else 0,0,
                       .08*sin(c.x*2+c.y) - max(0,radius-2.5)*.055))
        inv=obj.matrix_world.inverted()
        for vert in obj.data.vertices:
            d=obj.matrix_world@vert.co-c
            d.x*=width
            d.y*=width
            d.z*=zscale
            vert.co=inv@(c+offset+d)
        obj.data.update()
    connect()


def tree_v0():
    broadleaf(0)


def tree_v1():
    broadleaf(1)


def tree_v2():
    broadleaf(2)


def verify(stem):
    expected={"tree_v0":88,"tree_v1":68,"tree_v2":101}
    meshes=[obj for obj in bpy.context.scene.objects if obj.type=="MESH"]
    assert len(meshes)==expected[stem]
    assert all(len(obj.data.materials)==1 for obj in meshes)
    print("Largest support gap",verify_support())

