"""M04. Reconcile the exported iron jaw with the bamboo lob described in SQ-pots."""
from math import cos, sin, tau, hypot
import bpy


def trap():
    base = bpy.data.objects["base"]
    verts, faces, slots = [], [], []

    def point(r,a,z):
        return r*cos(a), r*sin(a), z

    def quad(a,b,c,d,slot):
        faces.append((a,b,c,d))
        slots.append(slot)

    # Narrow gaps between split bamboo staves. Darker weave at the wet foot.
    for i in range(24):
        start = len(verts)
        for row,(z,r) in enumerate(((0,.102),(.058,.11),(.16,.095),(.26,.055),(.3,.05))):
            a = tau*i/24 + .035*sin(z*11)
            verts.extend([point(r,a-.094,z),point(r,a+.094,z)])
            if row:
                j = start+row*2
                quad(j-2,j-1,j+1,j,1 if row==1 or i%5==0 else 0)

    # Each band hugs the changing radius. Two crossed dark wraps identify the clue.
    for z,r,width,slope,slot in [(.056,.111,.012,-.01,1),(.16,.096,.011,.29,1),
                                 (.253,.059,.009,.38,1),(.271,.055,.008,.125,2),
                                 (.282,.054,.006,.125,2),(.297,.051,.006,.125,1)]:
        first = len(verts)
        for i in range(24):
            a = tau*i/24
            dz = .004*sin(2*a+.5) if slot==2 and z<.28 else 0
            for h in (-width/2,width/2):
                verts.append(point(r-(h+dz)*slope,a,z+h+dz))
            j = first+i*2
            k = first+((i+1)%24)*2
            quad(j,k,k+1,j+1,slot)

    # The funnel can be seen through the open neck. Keep its centre clear.
    for i in range(16):
        a = tau*i/16
        j = len(verts)
        for r,z,w in ((.05,.297,.15),(.017,.207,.09)):
            verts.extend([point(r,a-w,z),point(r,a+w,z)])
        quad(j,j+1,j+3,j+2,1)
    for i in range(-5,6):
        x = i*.017
        length = (.102**2-x*x)**.5
        j = len(verts)
        for y in (-length,length):
            verts.extend([(x-.007,y,.003),(x+.007,y,.003)])
        quad(j,j+1,j+3,j+2,1)
    for side in (-1,1):
        j = len(verts)
        for x,y,z in [(0,-.054,.28),(.007*side,-.062,.264),
                      (.014*side,-.079,.221),(.011*side,-.091,.193+.012*side)]:
            verts.extend([(x-.003,y,z),(x+.003,y,z)])
        for k in range(j,j+6,2):
            quad(k,k+1,k+3,k+2,2)

    mesh = bpy.data.meshes.new("Split bamboo")
    mesh.from_pydata(verts,[],faces)
    for name,color in [("Reed",(.54,.32,.105)),("Bound cane",(.254,.122,.041)),
                       ("Black thread",(.009,.007,.008))]:
        mat = bpy.data.materials.new(name)
        mat.use_nodes = True
        mat.use_backface_culling = False
        shader = mat.node_tree.nodes.get("Principled BSDF")
        shader.inputs["Base Color"].default_value = (*color,1)
        shader.inputs["Roughness"].default_value = .85
        mesh.materials.append(mat)
    for poly,slot in zip(mesh.polygons,slots):
        poly.material_index = slot
    base.data = mesh


def verify(stem):
    obj = bpy.data.objects["base"]
    points = [obj.matrix_world@v.co for v in obj.data.vertices]
    assert abs(max(p.z for p in points)-.30)<1e-5 and abs(min(p.z for p in points))<1e-5
    assert min(hypot(p.x,p.y) for p in points if p.z>.2)>.016
    assert any(m.name=="Black thread" for m in obj.data.materials)
    assert sum(len(p.vertices)-2 for p in obj.data.polygons)<=800
