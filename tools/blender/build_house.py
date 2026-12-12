"""Thai wooden stilt house (ruean khruang sab) — proper proportions:
dominant steep roof with wide eaves, shorter wall band, visible stilts,
front porch with real staircase. Blender Z-up.
Run: blender -b -P build_house.py -- out.glb [variant]"""
import bpy, sys, math, random
from mathutils import Vector

argv = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
out = argv[0] if argv else "/home/ubuntu/monsoon_assets/blender/house.glb"
variant = int(argv[1]) if len(argv) > 1 else 0
rng = random.Random(777 + variant)
# variant-driven identity: size, palette, roof, extras — villages never repeat one facade
VW   = [4.8, 5.3, 4.2, 5.0][variant % 4]
VD   = [4.0, 4.4, 3.6, 4.1][variant % 4]
VWH  = [1.9, 2.05, 1.8, 1.9][variant % 4]
VRISE= [1.75, 1.55, 1.9, 1.65][variant % 4]
VOVH = [0.7, 0.85, 0.6, 0.75][variant % 4]
VPORCH=[1.3, 1.6, 0.9, 1.4][variant % 4]
TONE = [(1.0,1.0,1.0),(0.82,0.78,0.75),(1.05,1.0,0.9),(0.9,0.85,0.8)][variant % 4]
HAS_RAIL = variant % 4 != 1
SIDE_AWNING = variant % 4 == 1

bpy.ops.wm.read_factory_settings(use_empty=True)
scn = bpy.context.scene

TEXDIR = "/home/ubuntu/tools/monsoon/assets/models/props/"
def mat(name, rgb, rough=0.85, metal=0.0, tex=None):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1.0)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if tex:
        img = bpy.data.images.load(TEXDIR + tex)
        tn = m.node_tree.nodes.new("ShaderNodeTexImage")
        tn.image = img
        tn.projection = 'BOX'
        tn.projection_blend = 0.25
        m.node_tree.links.new(tn.outputs["Color"], b.inputs["Base Color"])
        # tint via multiply-ish: keep rgb dark so texture reads as weathered wood
        b.inputs["Base Color"].default_value = (*rgb, 1.0)
    return m

TONE = [(1.0,1.0,1.0),(0.82,0.78,0.75),(1.05,1.0,0.9),(0.9,0.85,0.8)][variant % 4]
# wood tones — weathered teak family
teak = mat("teak", (0.75*TONE[0], 0.68*TONE[1], 0.60*TONE[2]), tex="stilt_house_teak.jpg")
teak_d = mat("teak_dark", (0.55*TONE[0], 0.48*TONE[1], 0.42*TONE[2]), tex="stilt_house_darkwood.jpg")
teak_l = mat("teak_light", (0.85*TONE[0], 0.78*TONE[1], 0.68*TONE[2]), tex="stilt_house_pale.jpg")
zinc = mat("zinc_roof", (0.70, 0.72, 0.74), 0.55, 0.35, tex="stilt_house_zinc.jpg")
zinc_rust = mat("zinc_rust", (0.45, 0.30, 0.18), 0.7, 0.15)
cement = mat("cement", (0.35, 0.34, 0.30), 0.95)
clay = mat("clay", (0.50, 0.25, 0.14), 0.75)

objs = []
def box(name, loc, scale, material, rot=(0,0,0), bev=0.0):
    bpy.ops.mesh.primitive_cube_add(location=loc, rotation=rot)
    ob = bpy.context.object; ob.name = name
    ob.scale = (scale[0]/2, scale[1]/2, scale[2]/2)
    bpy.ops.object.transform_apply(scale=True)
    ob.data.materials.append(material)
    if bev:
        b = ob.modifiers.new("soft", 'BEVEL'); b.width = bev; b.segments = 2
    objs.append(ob)
    return ob

# dimensions — true proportions: roof dominates
W, D = VW, VD        # house body footprint
FH = 1.7               # floor height on stilts
WH = VWH             # wall height band
RISE = VRISE         # tall steep roof
OVH = VOVH           # generous eave overhang
PORCH = VPORCH       # front porch depth

# ---- stilts: grid of posts with cement footings
for ix in range(3):
    for iz in range(3):
        if ix == 1 and iz == 1: continue
        x = -W/2 + 0.35 + ix * (W - 0.7) / 2
        y = -D/2 + 0.35 + iz * (D - 0.7) / 2
        box("stilt", (x, y, FH/2), (0.15, 0.15, FH), teak_d)
        box("footing", (x, y, 0.08), (0.24, 0.24, 0.16), cement)
# lateral braces
for yy in [-D/2+0.35, D/2-0.35]:
    box("brace", (0, yy, FH*0.45), (W-0.7, 0.07, 0.09), teak_d)

# ---- floor deck with plank strips (alternating tone per plank)
pw = 0.22
n = int((W + 0.4) / pw)
for i in range(n):
    x = -(W+0.4)/2 + (i+0.5)*(W+0.4)/n
    box("fplank", (x, PORCH/2, FH + 0.03), ((W+0.4)/n - 0.012, D + PORCH + 0.35, 0.06), teak if i % 3 else teak_l)

# ---- walls: SHORT band of horizontal boards, ends at WH — roof takes over visually
rows = 6
bh = WH / rows
# door front-center-right, window left (front face is +y)
door_x = 0.9
win_x = -1.1
for face, fy, length, cx in [("front", D/2, W, 0), ("back", -D/2, W, 0)]:
    for i in range(rows):
        z = FH + bh*(i+0.5)
        m = teak if i % 3 else teak_l
        if face == "front":
            # door gap rows 0-4 at door_x width .8; window rows 2-4 at win_x width .9
            segs = [(-W/2, W/2)]
            dd = (door_x - 0.42, door_x + 0.42)
            ww = (win_x - 0.45, win_x + 0.45)
            cuts = []
            if i < 5: cuts.append(dd)
            if 2 <= i < 5: cuts.append(ww)
            pts = sorted(cuts)
            cur = -W/2
            for a, b in pts:
                if a - cur > 0.06:
                    box("wbd", ((cur+a)/2, fy, z), (a-cur-0.008, 0.05, bh-0.015), m)
                cur = b
            if W/2 - cur > 0.06:
                box("wbd", ((cur+W/2)/2, fy, z), (W/2-cur-0.008, 0.05, bh-0.015), m)
        else:
            box("wbd", (cx, fy, z), (length-0.04, 0.05, bh-0.015), m)
# side walls
for sx in [-1, 1]:
    for i in range(rows):
        z = FH + bh*(i+0.5)
        m = teak if i % 3 else teak_l
        box("wside", (sx*W/2, 0, z), (0.05, D-0.04, bh-0.015), m)
# corner posts
for sx in [-1,1]:
    for sy in [-1,1]:
        box("cpost", (sx*W/2, sy*D/2, FH+WH/2), (0.12, 0.12, WH), teak_d)
# door: ajar panel + frame
box("doorf1", (door_x-0.45, D/2, FH+0.95), (0.07, 0.09, 1.9), teak_d)
box("doorf2", (door_x+0.45, D/2, FH+0.95), (0.07, 0.09, 1.9), teak_d)
door = box("door", (door_x-0.18, D/2+0.10, FH+0.9), (0.72, 0.04, 1.75), teak_l, rot=(0,0,-0.4), bev=0.01)
# window shutters propped open
box("shut1", (win_x-0.30, D/2+0.28, FH+bh*3.5), (0.45, 0.03, 0.75), teak, rot=(0.9,0,0))
box("shut2", (win_x+0.30, D/2+0.28, FH+bh*3.5), (0.45, 0.03, 0.75), teak, rot=(0.9,0,0))

# ---- ROOF: the dominant element — big steep gable, wide eaves, ribbed zinc panels
top_z = FH + WH
half_run = D/2 + OVH
rlen = math.hypot(half_run, RISE)
ang = math.atan2(RISE, half_run)
zmid = top_z + RISE/2
# each slope: rotated panel; rotate about x-axis (slopes face front/back)
for sgn in [-1, 1]:
    cy = sgn * half_run/2
    # panel as box rotated; center positioned along the slope
    cx0 = 0
    cz0 = top_z + RISE/2
    yy = sgn * (half_run/2)
    panel = box("roof", (cx0, yy, cz0), (W + 2*OVH, rlen, 0.06), zinc, rot=(-sgn*ang, 0, 0))
# ridge cap
box("ridge", (0, 0, top_z + RISE + 0.01), (W + 2*OVH, 0.12, 0.08), zinc_rust)
# zinc ribs along slopes (thin strips following the slope)
for sgn in [-1, 1]:
    for xi in range(9):
        x = -(W+2*OVH)/2 + (xi+0.5)*(W+2*OVH)/9
        yy = sgn * (half_run/2)
        box("rib", (x, yy, zmid + 0.035), (0.05, rlen*0.98, 0.025), zinc_rust if xi%4==0 else zinc, rot=(-sgn*ang, 0, 0))
# gable infill: triangular stepped boards at both ends
for sx in [-1, 1]:
    for r2 in range(5):
        f = r2 / 5.0
        ww2 = (D + 2*OVH) * (1 - f - 0.14)
        if ww2 < 0.12: break
        box("gable", (sx*W/2, 0, top_z + f*RISE + RISE/10), (0.05, ww2, RISE/5 - 0.02), teak_d if r2%2 else teak)

# ---- staircase to porch: proper assembled stair with stringers+handrails
steps = 7
run = 0.28
rise = FH / steps
start_y = D/2 + PORCH + steps*run + 0.1   # bottom step furthest out
for i in range(steps):
    z = rise*(i+1) - 0.03
    y = D/2 + PORCH + 0.12 + (steps-1-i)*run + run/2
    box("step", (door_x, y, z), (1.0, run+0.04, 0.06), teak_l if i%2 else teak)
total_run = (steps-1)*run + run
ang2 = math.atan2(FH, total_run)
slen = math.hypot(FH, total_run) + 0.15
midy = D/2 + PORCH + 0.12 + total_run/2
for x in [door_x-0.48, door_x+0.48]:
    # stringer rotated about x-axis: descends toward +y
    box("stringer", (x, midy, FH/2 - 0.05), (0.07, slen, 0.14), teak_d, rot=(-ang2, 0, 0))
    # handrail posts
    for f in [0.1, 0.5, 0.9]:
        py = D/2 + PORCH + 0.12 + total_run*(1-f)
        pz = FH*f
        box("hpost", (x, py, pz+0.40), (0.05, 0.05, 0.80), teak)
    # sloped handrail
    box("hrail", (x, midy, FH/2 + 0.72), (0.055, slen*0.95, 0.08), teak, rot=(-ang2, 0, 0))
# porch side rails
for sx in ([-1, 1] if HAS_RAIL else [1]):
    px = sx*(W/2 + 0.2)
    box("prail", (px, D/2 + PORCH/2, FH + 0.48), (0.05, PORCH, 0.06), teak)
    for py in [D/2 + 0.15, D/2 + PORCH/2, D/2 + PORCH - 0.1]:
        box("ppost", (px, py, FH + 0.24), (0.045, 0.045, 0.48), teak)

# ---- under-house: water jar + firewood + basket
bpy.ops.mesh.primitive_uv_sphere_add(radius=0.22, segments=10, ring_count=8, location=(-1.1, -0.6, 0.26))
jar = bpy.context.object; jar.scale.z = 1.15; jar.data.materials.append(clay); objs.append(jar)
bpy.ops.mesh.primitive_torus_add(major_radius=0.09, minor_radius=0.03, major_segments=10, minor_segments=4, location=(-1.1, -0.6, 0.47))
objs.append(bpy.context.object); objs[-1].data.materials.append(clay)
for i in range(5):
    box("fw", (1.0 + (i%2)*0.13 - 0.06, -0.8, 0.08 + (i//2)*0.14), (0.10, 0.65, 0.10), teak_d, rot=(0, (i*7)%10*0.02, 0))

# ---- interior furniture: table, drawer cabinet, sleeping mat, wall shelf (lootable scenery)
iz = FH + 0.06  # interior floor surface
# dining table with 4 legs + top, mid-room left
tx, ty = -1.2, 0.3
box("table_top", (tx, ty, iz + 0.72), (1.3, 0.8, 0.05), teak_l)
for lx in [-0.55, 0.55]:
    for ly in [-0.3, 0.3]:
        box("table_leg", (tx+lx, ty+ly, iz + 0.36), (0.07, 0.07, 0.72), teak_d)
# drawer cabinet against back-right wall: carcass + 3 drawer faces with knobs
cx2, cy2 = W/2 - 0.55, -D/2 + 0.42
box("cabinet", (cx2, cy2, iz + 0.55), (0.9, 0.55, 1.1), teak_d)
for dr in range(3):
    box("drawer", (cx2, cy2 + 0.29, iz + 0.25 + dr*0.32), (0.78, 0.04, 0.26), teak_l if dr%2 else teak)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.03, segments=8, ring_count=6, location=(cx2, cy2 + 0.33, iz + 0.25 + dr*0.32))
    knob = bpy.context.object; knob.data.materials.append(zinc_rust); objs.append(knob)
# sleeping mat: thin rolled mat along left-back
mx, my = -W/2 + 0.95, -D/2 + 0.85
box("mat", (mx, my, iz + 0.025), (0.85, 1.9, 0.045), clay if variant%2 else teak_l)
box("pillow", (mx, my - 0.7, iz + 0.09), (0.5, 0.3, 0.12), clay)
# wall shelf on back wall with jars
box("shelf", (0.3, -D/2 + 0.18, iz + 1.25), (1.4, 0.3, 0.04), teak)
for jx in [-0.2, 0.25, 0.65]:
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.09, segments=8, ring_count=6, location=(jx, -D/2 + 0.18, iz + 1.36))
    sj = bpy.context.object; sj.scale.z = 1.2; sj.data.materials.append(clay); objs.append(sj)
# small side awning lean-to for variant 1
if SIDE_AWNING:
    box("leanto", (-W/2 - 0.8, 0.2, FH + 0.9), (1.6, D*0.8, 0.05), zinc, rot=(0, 0, 0.18))
    box("leanto_post", (-W/2 - 1.4, 0.9, (FH+0.4)/2), (0.09, 0.09, FH + 0.4), teak_d)
    box("leanto_post", (-W/2 - 1.4, -0.6, (FH+0.4)/2), (0.09, 0.09, FH + 0.4), teak_d)

# box-project UVs per object so exported mesh carries uv maps
for o in objs:
    bpy.ops.object.select_all(action='DESELECT')
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.convert(target='MESH')
    if o.type == 'MESH':
        bpy.ops.object.mode_set(mode='EDIT')
        bpy.ops.mesh.select_all(action='SELECT')
        bpy.ops.uv.cube_project(cube_size=0.5)
        bpy.ops.object.mode_set(mode='OBJECT')
bpy.ops.object.select_all(action='DESELECT')
for o in objs: o.select_set(True)
bpy.context.view_layer.objects.active = objs[0]
bpy.ops.object.join()
bpy.context.object.name = "StiltHouse"
bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', export_yup=True,
    export_apply=True, export_materials='EXPORT')
print("HSE-OK", out)
