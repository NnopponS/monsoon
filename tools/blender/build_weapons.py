"""Melee weapons + flare pistol for MONSOON. Blender Z-up.
Run: blender -b -P build_weapons.py -- outdir"""
import bpy, sys, math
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

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def box(name, loc, scale, material, rot=(0,0,0)):
    bpy.ops.mesh.primitive_cube_add(location=loc, rotation=rot)
    ob = bpy.context.object; ob.name = name
    ob.scale = (scale[0]/2, scale[1]/2, scale[2]/2)
    bpy.ops.object.transform_apply(scale=True)
    ob.data.materials.append(material)
    bevel = ob.modifiers.new("soft", 'BEVEL'); bevel.width = min(scale) * 0.18; bevel.segments = 2
    return ob

def cyl(name, loc, radius, depth, material, rot=(0,0,0), taper=1.0, verts=12):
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
    bpy.context.object.name = path.split("/")[-1].replace(".glb","")
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', export_yup=True,
        export_apply=True, export_materials='EXPORT')
    print("WPN-OK", path)

# ---------- 1. hardwood club (thon) ----------
reset()
wood = mat("club_wood", (0.42, 0.30, 0.18), 0.8)
wood2 = mat("club_dark", (0.30, 0.20, 0.11), 0.85)
objs = []
# slightly tapered club lying along z after export; build along z-up then rotate
body = cyl("club_body", (0, 0, 0.30), 0.035, 0.60, wood, taper=0.78, verts=10)
objs.append(body)
# grip rings
for i, z in enumerate([0.06, 0.11, 0.16]):
    bpy.ops.mesh.primitive_torus_add(major_radius=0.036, minor_radius=0.006, major_segments=10, minor_segments=4, location=(0,0,z))
    objs.append(bpy.context.object)
    objs[-1].data.materials.append(wood2)
# worn knob end
bpy.ops.mesh.primitive_uv_sphere_add(radius=0.042, segments=10, ring_count=8, location=(0,0,0.005))
objs.append(bpy.context.object); objs[-1].data.materials.append(wood2); objs[-1].scale.z = 0.6
finish(objs, outdir + "/club.glb")

# ---------- 2. thai utility knife ----------
reset()
steel = mat("blade_steel", (0.62, 0.64, 0.66), 0.35, 0.85)
steel_dark = mat("blade_patina", (0.35, 0.37, 0.38), 0.55, 0.6)
handle_m = mat("knife_handle", (0.36, 0.24, 0.13), 0.8)
brass = mat("brass", (0.55, 0.44, 0.20), 0.4, 0.8)
objs = []
# blade: flattened tapered box with clipped tip — build along +z
mesh = bpy.data.meshes.new("blade")
bw = 0.016; bl = 0.24; th = 0.0035
verts = [
    (-bw, -th, 0), (bw, -th, 0), (bw, th, 0), (-bw, th, 0),          # base
    (-bw*0.8, -th, bl*0.82), (bw*0.8, -th, bl*0.82), (bw*0.8, th, bl*0.82), (-bw*0.8, th, bl*0.82),
    (0, -th*0.5, bl), (0, th*0.5, bl),                                # tip
]
faces = [
    (0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),
    (4,5,8),(5,6,8),(6,7,9,8),(7,4,8,9),(4,5,6,7) if False else (0,3,2,1),
]
mesh.from_pydata(verts, [], faces)
mesh.materials.append(steel)
blade = bpy.data.objects.new("blade", mesh)
bpy.context.scene.collection.objects.link(blade)
blade.location = (0, 0, 0.10)
objs.append(blade)
# bolster
objs.append(cyl("bolster", (0,0,0.095), 0.012, 0.018, brass, verts=8))
# handle: rounded rectangle
h = box("handle", (0, 0, 0.035), (0.024, 0.018, 0.10), handle_m)
objs.append(h)
# handle rivets
for z in [0.02, 0.05, 0.08]:
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.0035, segments=6, ring_count=4, location=(0, -0.010, z))
    objs.append(bpy.context.object); objs[-1].data.materials.append(brass)
finish(objs, outdir + "/knife.glb")

# ---------- 3. flare pistol ----------
reset()
gunmetal = mat("gunmetal", (0.16, 0.17, 0.19), 0.45, 0.75)
grip_m = mat("flare_grip", (0.42, 0.26, 0.14), 0.75)
flare_red = mat("flare_red", (0.55, 0.10, 0.08), 0.5)
objs = []
# barrel along +z
objs.append(cyl("barrel", (0, 0, 0.19), 0.021, 0.13, gunmetal, taper=0.9, verts=12))
# barrel rim
bpy.ops.mesh.primitive_torus_add(major_radius=0.021, minor_radius=0.004, major_segments=12, minor_segments=4, location=(0,0,0.253))
objs.append(bpy.context.object); objs[-1].data.materials.append(gunmetal)
# frame body
objs.append(box("frame", (0, 0, 0.115), (0.030, 0.026, 0.06), gunmetal))
# hammer
hm = box("hammer", (0, 0.010, 0.095), (0.008, 0.012, 0.028), gunmetal, rot=(0.5,0,0))
objs.append(hm)
# trigger guard: torus squashed
bpy.ops.mesh.primitive_torus_add(major_radius=0.016, minor_radius=0.003, major_segments=10, minor_segments=4, location=(0,0,0.065))
tg = bpy.context.object; tg.scale=(0.7,1.0,1.2); tg.data.materials.append(gunmetal)
objs.append(tg)
# grip angled back
gr = box("grip", (0, 0.012, 0.028), (0.028, 0.030, 0.065), grip_m, rot=(0.35,0,0))
objs.append(gr)
# a loaded red flare visible in the muzzle
objs.append(cyl("flare_tip", (0, 0, 0.252), 0.017, 0.012, flare_red, verts=10))
finish(objs, outdir + "/flaregun.glb")
