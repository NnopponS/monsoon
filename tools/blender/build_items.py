"""Small pickup/examine items: oil can, candle, incense bundle, battery, cassette tape.
Run: blender -b -P build_items.py -- outdir"""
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
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', export_yup=True,
        export_apply=True, export_materials='EXPORT')
    print("ITM-OK", path)

# ---- oil can: red tin with spout + cap
reset()
tin = mat("tin_red", (0.48, 0.15, 0.11), 0.5, 0.4)
tin2 = mat("tin_cap", (0.55, 0.52, 0.45), 0.4, 0.7)
objs = [cyl("can", (0,0,0.065), 0.048, 0.13, tin, taper=0.92, verts=12)]
objs.append(cyl("cap", (0,0,0.135), 0.016, 0.014, tin2, verts=10))
sp = cyl("spout", (0.030,0,0.155), 0.010, 0.075, tin2, rot=(0,0.7,0), taper=0.55, verts=8)
objs.append(sp)
# handle strip
hb = box("handle", (-0.035,0,0.10), (0.008,0.012,0.07), tin2, rot=(0,0,0.15), bev=0.4)
objs.append(hb)
finish(objs, outdir + "/oilcan.glb")

# ---- candle: wax cylinder with drip texture bumps + wick
reset()
wax = mat("wax", (0.88, 0.82, 0.66), 0.55)
wick_m = mat("wick", (0.08, 0.06, 0.05), 0.9)
objs = [cyl("candle", (0,0,0.05), 0.016, 0.10, wax, taper=0.96, verts=12)]
objs.append(cyl("wick", (0,0,0.108), 0.002, 0.018, wick_m, verts=6))
# wax drips
import random
r = random.Random(7)
for i in range(5):
    a = r.uniform(0, math.tau)
    l = r.uniform(0.02, 0.05)
    d = cyl("drip", (math.cos(a)*0.015, math.sin(a)*0.015, 0.10-l/2), 0.0035, l, wax, taper=0.5, verts=6)
    objs.append(d)
finish(objs, outdir + "/candle.glb")

# ---- incense bundle: fan of thin sticks tied with red band
reset()
stick = mat("incense", (0.45, 0.28, 0.14), 0.85)
tipm = mat("tip", (0.35, 0.10, 0.08), 0.8)
band = mat("band", (0.6, 0.12, 0.10), 0.7)
objs = []
for i in range(9):
    a = (i - 4) * 0.05
    st = cyl("st", (math.sin(a)*0.02, 0, 0.065), 0.0016, 0.13, stick, rot=(a,0,0), verts=5)
    objs.append(st)
    objs.append(cyl("tip", (math.sin(a)*0.04, 0, 0.125), 0.0018, 0.012, tipm, rot=(a,0,0), verts=5))
objs.append(cyl("band", (0,0,0.03), 0.012, 0.018, band, verts=8))
finish(objs, outdir + "/incense.glb")

# ---- battery: D-cell with brass cap + label band
reset()
cell = mat("cell", (0.15, 0.15, 0.16), 0.4, 0.5)
lbl = mat("label", (0.75, 0.55, 0.12), 0.6)
capm = mat("cap", (0.6, 0.55, 0.4), 0.3, 0.8)
objs = [cyl("body", (0,0,0.03), 0.017, 0.06, cell, verts=12)]
objs.append(cyl("label", (0,0,0.032), 0.0175, 0.028, lbl, verts=12))
objs.append(cyl("cap", (0,0,0.064), 0.006, 0.008, capm, verts=8))
finish(objs, outdir + "/battery.glb")

# ---- cassette tape: shell + reels visible through window + label strip
reset()
shell = mat("shell", (0.12, 0.12, 0.13), 0.45)
shell2 = mat("shell_b", (0.75, 0.72, 0.62), 0.6)
reel = mat("reel", (0.85, 0.85, 0.85), 0.4)
tapem = mat("tape", (0.16, 0.10, 0.06), 0.6)
objs = [box("shell", (0,0,0.008), (0.10, 0.064, 0.014), shell, bev=0.1)]
# top half lighter shell
objs.append(box("shelltop", (0,0,0.013), (0.10, 0.064, 0.005), shell2, bev=0.08))
# window
objs.append(box("window", (0,0,0.0165), (0.06, 0.028, 0.004), shell, bev=0.1))
# two reels
for x in [-0.021, 0.021]:
    objs.append(cyl("reel", (x,0,0.018), 0.010, 0.003, reel, verts=12))
    # tape wound: dark ring
    bpy.ops.mesh.primitive_torus_add(major_radius=0.007, minor_radius=0.0035, major_segments=12, minor_segments=4, location=(x,0,0.018))
    objs.append(bpy.context.object); objs[-1].data.materials.append(tapem)
# label strip
objs.append(box("label", (0, -0.0335, 0.010), (0.08, 0.002, 0.010), shell2, bev=0.0))
finish(objs, outdir + "/cassette.glb")
