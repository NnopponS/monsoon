"""Preta: smooth, sunk-in ribcage, bowed neck and pinhole mouth.
Blender: blender -b -P tools/blender/refine_g02.py -- original.glb candidate.glb
Uses the checked-in asset for original pose, extremities and material textures.
"""
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

src, out = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
skin = bpy.data.materials["ash_skin"]
dark = bpy.data.materials["mouth"]
texture_dir = Path(__file__).resolve().parents[2] / "assets/models/enemies/ghosts"
texture = bpy.data.images.load(str(texture_dir / "g02_preta_preta ash-grey veined skin.jpg"))
def apply_image(material, image):
    nodes = material.node_tree.nodes
    texnode = nodes.new("ShaderNodeTexImage")
    texnode.image = image
    material.node_tree.links.new(texnode.outputs["Color"], nodes.get("Principled BSDF").inputs["Base Color"])

apply_image(skin,texture)
cloth=bpy.data.materials["rot_cloth"]
apply_image(cloth,bpy.data.images.load(str(texture_dir / "g02_preta_preta rotten waist cloth.jpg")))

def gaussian(value, center, radius):
    return math.exp(-((value - center) / radius) ** 2)

def loft(name, count, levels, sample, material):
    vertices = [sample(i / (levels - 1), j * math.tau / count)
                for i in range(levels) for j in range(count)]
    faces = [(i * count+j, i * count+(j+1)%count,
              (i+1)*count+(j+1)%count, (i+1)*count+j)
             for i in range(levels-1) for j in range(count)]
    faces += [tuple(reversed(range(count))), tuple(range((levels-1)*count, levels*count))]
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.materials.append(material)
    uv = mesh.uv_layers.new()
    for poly in mesh.polygons:
        poly.use_smooth = len(poly.vertices) == 4
        ids = [mesh.loops[k].vertex_index % count for k in poly.loop_indices]
        wraps = 0 in ids and count-1 in ids and len(poly.vertices) == 4
        for k, j in zip(poly.loop_indices, ids):
            idx = mesh.loops[k].vertex_index
            uv.data[k].uv = ((count if wraps and j == 0 else j) / count,
                             (idx // count) / (levels - 1))
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj

# Contour from pelvic brim to the base of the neck. Ribs are folds in this
# surface, not floating rows of pale hoops that ring its back.
profile = [(1.36,.113,.085,.01),(1.46,.154,.117,.029),(1.57,.227,.177,.054),
           (1.70,.216,.169,.043),(1.78,.164,.134,.022),(1.88,.093,.086,.008),
           (2.00,.099,.082,.002),(2.11,.145,.076,-.007),(2.16,.12,.063,-.008),
           (2.209,.041,.041,-.014)]

def contour(z):
    for i in range(1, len(profile)):
        a,b=profile[i-1],profile[i]
        if z <= b[0]:
            t=(z-a[0])/(b[0]-a[0])
            return tuple(a[j]+(b[j]-a[j])*t for j in range(1,4))
    return profile[-1][1:]

def torso(t,a):
    z=1.36 + .849*t
    rx,ry,cy=contour(z)
    x=rx*math.cos(a)
    f=max(0,math.sin(a))
    ribs=sum(gaussian(z,h + .19*abs(x),.017) for h in (1.86,1.934,2.0))
    spine=gaussian(x,0,.032)
    y=cy+(ry+.018*ribs*(1-.66*spine)*f)*math.sin(a)
    y+=.01*gaussian(z,2.08,.036)*f*spine
    return x,y,z

def neck(t,a):
    z=2.15+.33*t
    width=.031+.016*gaussian(t,.06,.22)+.008*gaussian(t,.95,.22)
    x=.021*t*t+width*math.cos(a)
    y=-.021+.065*t*t+width*.93*math.sin(a)
    return x,y,z

def head(t,a):
    z=2.425+.241*t
    ring=max(.035, math.sin(math.pi*t)**.66)
    x=.02+math.cos(a)*(.081-.015*gaussian(t,.17,.16))*ring
    front=max(0,math.sin(a))
    face_x=x-.02
    y=.044+math.sin(a)*.091*ring
    y+=front**3 * (
        -.025*gaussian(z,2.57,.023)*gaussian(abs(face_x),.036,.023)
        +.025*gaussian(z,2.537,.034)*gaussian(face_x,0,.016)
        +.013*gaussian(z,2.51,.023)*gaussian(abs(face_x),.047,.015)
        -.019*gaussian(z,2.486,.014)*gaussian(face_x,0,.012)
        +.009*gaussian(z,2.457,.017)*gaussian(face_x,0,.028))
    return x,y,z

def limb(name, points, radii, material, sides=12):
    # A Catmull-Rom sweep blends the elbow and wrist into the same surface.
    positions = [Vector(p) for p in points]
    def interp(values, idx, u):
        a,b,c,d=[values[max(0,min(len(values)-1,idx+k))] for k in (-1,0,1,2)]
        return .5*((2*b)+(-a+c)*u+(2*a-5*b+4*c-d)*u*u+(-a+3*b-3*c+d)*u*u*u)
    def frame(t, a):
        l=t*(len(positions)-1)
        i=min(int(l),len(positions)-2)
        u=l-i
        pos=interp(positions,i,u)
        direction=(interp(positions,i,u+.004)-interp(positions,i,u-.004)).normalized()
        bx=direction.cross(Vector((0,1,0))).normalized()
        by=bx.cross(direction).normalized()
        rad=max(.001,interp(radii,i,u))
        return pos+rad*(math.cos(a)*bx+math.sin(a)*by)
    return loft(name,sides,(len(points)-1)*4+1,frame,material)

remove={"belly","bellyband","chest","rib","shoulders","neck","head","mouth","eye","hairtuft",
        "upperarm","elbow","forearm","wrist","hand","claw","shin","knee","thigh","waistcloth","rag"}
for obj in list(bpy.context.scene.objects):
    if obj.name.split(".")[0] in remove:
        bpy.data.objects.remove(obj,do_unlink=True)
    elif obj.type=="MESH":
        if obj.name.split(".")[0]=="foot":
            obj.data.materials[0]=skin
        for poly in obj.data.polygons:
            poly.use_smooth = True

for side in (-1, 1):
    s=float(side)
    limb("Preta · continuous arm",[(s*.115,-.008,2.115),(s*.161,.004,2.086),
         (s*.198,.025,1.845),(s*.212,.014,1.62),(s*.216,.044 if s<0 else -.018,1.36),
         (s*.204,.045 if s<0 else -.032,1.14),(s*.20,.056 if s<0 else -.018,1.016)],
         [.042,.039,.030,.033,.028,.022,.025],skin)
    for finger in range(4):
        x=s*.20+(finger-1.5)*.012
        y=.052 if s<0 else -.023
        limb("Preta · tapered fingers",[(x,y,1.026),(x,y+.004,.986),
             (x-.003*s,y+.014,.951+abs(finger-1.6)*.008)],[.008,.006,.0015],skin,8)
    limb("Preta · bent leg",[(s*.108,-.003,1.387),(s*.102,-.013,1.15),
         (s*.089,.016,.743),(s*.094,-.016,.54),(s*.090,.012,.07),(s*.09,.018,.024)],
         [.051,.047,.041,.035,.027,.036],skin)

def waist(t,a):
    hem=1.09 + .079*math.sin(3*a+.1)+.022*math.sin(7*a)
    x=(.14+.02*(1-t))*math.cos(a)
    y=.01+(.134+.024*(1-t))*math.sin(a)
    fold=.007*math.cos(13*a)*(1-t**2)
    return x+fold*math.cos(a),y+fold*math.sin(a),hem+(1.465-hem)*t

loft("Preta · torn waistcloth",42,9,waist,cloth)
loft("Preta · drawn rib cage",28,35,torso,skin)
loft("Preta · bowed neck",20,13,neck,skin)
loft("Preta · hollow sockets",40,33,head,skin)
# Keep the myth's needle-sized mouth, set down into the depression.
bpy.ops.mesh.primitive_uv_sphere_add(segments=12,ring_count=8,location=(.02,.099,2.486))
mouth=bpy.context.object
mouth.name="Preta · needle mouth"
mouth.scale=(.006,.010,.012)
mouth.data.materials.append(dark)
for side in (-1,1):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=12,ring_count=8,
        location=(.02+side*.033,.101,2.569 + side*.003))
    lid=bpy.context.object
    lid.name="Preta · socket shadow"
    lid.scale=(.014,.011,.005)
    lid.rotation_euler.y=side*.22
    lid.data.materials.append(dark)
fingers = [o for o in bpy.context.scene.objects if o.name.startswith("Preta · tapered fingers")]
bpy.ops.object.select_all(action="DESELECT")
for obj in fingers:
    obj.select_set(True)
bpy.context.view_layer.objects.active = fingers[0]
bpy.ops.object.join()
bpy.ops.export_scene.gltf(filepath=out,export_format="GLB",export_animations=True)
