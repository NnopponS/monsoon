"""Batch 2: kite, animal trap, flower garland, herb bundle. Blender Z-up."""
import bpy, sys, math, random
from mathutils import Vector

argv = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
outdir = argv[0] if argv else "/home/ubuntu/monsoon_assets/blender"

def mat(name, rgb, rough=0.7, metal=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1.0)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    return m

def reset(): bpy.ops.wm.read_factory_settings(use_empty=True)

def box(name, loc, scale, material, rot=(0,0,0), bev=0.15):
    bpy.ops.mesh.primitive_cube_add(location=loc, rotation=rot)
    ob = bpy.context.object; ob.name = name
    ob.scale = (scale[0]/2, scale[1]/2, scale[2]/2)
    bpy.ops.object.transform_apply(scale=True)
    ob.data.materials.append(material)
    if bev:
        b = ob.modifiers.new("soft", 'BEVEL'); b.width = min(scale) * bev; b.segments = 2
    return ob

def cyl(name, loc, radius, depth, material, rot=(0,0,0), taper=1.0, verts=10):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=radius, radius2=radius*taper,
        depth=depth, location=loc, rotation=rot)
    ob = bpy.context.object; ob.name = name
    ob.data.materials.append(material)
    return ob

def finish(objs, path):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.convert(target='MESH')
    bpy.ops.object.join()
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', export_yup=True,
        export_apply=True, export_materials='EXPORT')
    print("ITM-OK", path)

# ---- thai kite (wau): diamond sail + bamboo spars + tail
reset()
sail = mat("sail", (0.82, 0.72, 0.55), 0.75)
sail2 = mat("sail_paint", (0.65, 0.20, 0.14), 0.7)
bamboo = mat("bamboo", (0.55, 0.44, 0.24), 0.8)
objs = []
# diamond sail: two triangles as flattened mesh in x-z plane
mesh = bpy.data.meshes.new("sail")
w2, h2 = 0.19, 0.26
verts = [(0,-0.004,h2), (w2,-0.004,0), (0,-0.004,-h2*0.7), (-w2,-0.004,0),
         (0,0.004,h2), (w2,0.004,0), (0,0.004,-h2*0.7), (-w2,0.004,0)]
faces = [(0,1,2,3),(7,6,5,4),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)]
mesh.from_pydata(verts, [], faces)
mesh.materials.append(sail)
ob = bpy.data.objects.new("sail", mesh)
bpy.context.scene.collection.objects.link(ob)
ob.location.z = 0.30
objs.append(ob)
# painted center diamond
mesh2 = bpy.data.meshes.new("sailc")
s2 = 0.5
verts2 = [(0,-0.008,h2*s2+0.10), (w2*s2,-0.008,0.10), (0,-0.008,-h2*0.7*s2+0.10), (-w2*s2,-0.008,0.10)]
mesh2.from_pydata(verts2, [], [(0,1,2,3)])
mesh2.materials.append(sail2)
ob2 = bpy.data.objects.new("sailc", mesh2)
bpy.context.scene.collection.objects.link(ob2)
ob2.location.z = 0.20
objs.append(ob2)
# spars: cross of bamboo
objs.append(cyl("spar_v", (0,0,0.30), 0.004, h2*2*0.92, bamboo, verts=6))
sp_h = cyl("spar_h", (0,0,0.30), 0.004, w2*2*1.05, bamboo, rot=(0,math.pi/2,0), verts=6)
objs.append(sp_h)
# tail: string of small paper bows
for i in range(4):
    z = 0.30 - h2*0.7 - 0.05 - i*0.06
    bpy.ops.mesh.primitive_torus_add(major_radius=0.014, minor_radius=0.005, major_segments=6, minor_segments=3, location=(0,0,z))
    objs.append(bpy.context.object); objs[-1].data.materials.append(sail2)
finish(objs, outdir + "/kite.glb")

# ---- animal trap: rusty spring jaws
reset()
iron = mat("iron", (0.30, 0.24, 0.18), 0.55, 0.7)
rust = mat("rust", (0.42, 0.22, 0.10), 0.8, 0.2)
objs = [box("base", (0,0,0.008), (0.09, 0.09, 0.012), iron, bev=0.2)]
# two half-jaws: curved rows of teeth arcs
for sgn in [-1, 1]:
    bpy.ops.mesh.primitive_torus_add(major_radius=0.038, minor_radius=0.006, major_segments=12, minor_segments=4,
        location=(0,0,0.03), rotation=(math.pi/2, 0, 0))
    jaw = bpy.context.object
    jaw.scale = (1, 1, 0.5)
    jaw.data.materials.append(rust)
    objs.append(jaw)
    break  # single ring reads as the jaw hoop
# teeth spikes around the hoop
for i in range(10):
    a = math.tau * i / 10
    x, y = math.cos(a)*0.038, math.sin(a)*0.038
    sp = cyl("tooth", (x*0.9, y*0.9, 0.035), 0.0035, 0.02, iron, rot=(0.5*math.sin(a), -0.5*math.cos(a), 0), taper=0.1, verts=5)
    objs.append(sp)
# spring box
objs.append(box("spring", (0,0.032,0.025), (0.03,0.02,0.025), rust, bev=0.2))
finish(objs, outdir + "/trap.glb")

# ---- flower garland (phuang malai): string of jasmine + marigold
reset()
jas = mat("jasmine", (0.92, 0.90, 0.82), 0.6)
mari = mat("marigold", (0.85, 0.55, 0.10), 0.65)
leafm = mat("leaf", (0.20, 0.35, 0.15), 0.8)
objs = []
r = random.Random(3)
# arc of small spheres alternating
for i in range(11):
    t = i / 10.0
    a = math.pi * (0.15 + 0.7 * t)
    x = math.cos(a) * 0.055
    z = math.sin(a) * 0.055 + 0.01
    m = mari if i % 4 == 0 else jas
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.011 if i%4 else 0.013, segments=8, ring_count=6, location=(x, 0, z))
    objs.append(bpy.context.object); objs[-1].data.materials.append(m)
# leaf accents
for i in [2, 5, 8]:
    t = i / 10.0
    a = math.pi * (0.15 + 0.7 * t)
    x = math.cos(a) * 0.055
    z = math.sin(a) * 0.055 + 0.01
    lf = box("leaf", (x, -0.012, z), (0.02, 0.004, 0.010), leafm, rot=(0, 0.4, 0.3), bev=0.3)
    objs.append(lf)
# hanger loop
bpy.ops.mesh.primitive_torus_add(major_radius=0.014, minor_radius=0.003, major_segments=8, minor_segments=4, location=(0, 0, 0.075))
objs.append(bpy.context.object); objs[-1].data.materials.append(jas)
finish(objs, outdir + "/flowers.glb")

# ---- herb bundle: tied lemongrass + kaffir leaves
reset()
grass = mat("lemongrass", (0.45, 0.55, 0.25), 0.8)
leaf2 = mat("kaffir", (0.16, 0.32, 0.12), 0.75)
twine = mat("twine", (0.55, 0.42, 0.24), 0.85)
objs = []
for i in range(7):
    a = (i - 3) * 0.07
    st = cyl("stalk", (math.sin(a)*0.015, 0, 0.06), 0.004, 0.12, grass, rot=(a, 0, a*0.5), taper=0.4, verts=5)
    objs.append(st)
# flat leaves
for i in range(4):
    a = (i - 1.5) * 0.25
    lf = box("kleaf", (math.sin(a)*0.02, 0.005, 0.09), (0.014, 0.002, 0.10), leaf2, rot=(a*0.6, 0, a), bev=0.3)
    objs.append(lf)
objs.append(cyl("tie", (0,0,0.035), 0.016, 0.015, twine, verts=8))
finish(objs, outdir + "/herbs.glb")
