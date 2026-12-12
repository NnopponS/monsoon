"""Coconut palm — Blender native Z-up. GLB export converts to Y-up for Godot.
Run: ~/blender/blender -b -P build_palm.py -- out.glb [variant]"""
import bpy, sys, math, random
from mathutils import Vector

argv = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
out = argv[0] if argv else "/home/ubuntu/monsoon_assets/blender/palm.glb"
variant = int(argv[1]) if len(argv) > 1 else 0
rng = random.Random(2547 + variant)

bpy.ops.wm.read_factory_settings(use_empty=True)
scn = bpy.context.scene

def mat(name, rgb, rough=0.85):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*rgb, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    return m

bark_m = mat("bark", (0.30, 0.24, 0.17))
ring_m = mat("bark_ring", (0.20, 0.15, 0.10))
leaf_m = mat("leaf", (0.14, 0.28, 0.12), 0.8)
leaf2_m = mat("leaf_dark", (0.09, 0.20, 0.09), 0.8)
rib_m = mat("rib", (0.33, 0.36, 0.15))
coco_m = mat("coconut", (0.28, 0.32, 0.12))

H = rng.uniform(6.5, 8.0)          # trunk height (Z-up)
LEAN = rng.uniform(0.10, 0.22)     # gentle lean fraction of height
lean_dir = rng.uniform(0, math.tau)

parts = []

def tube(name, pts, radii, material, bevel, resolution=2):
    cu = bpy.data.curves.new(name, 'CURVE')
    cu.dimensions = '3D'
    spl = cu.splines.new('BEZIER')
    spl.bezier_points.add(len(pts) - 1)
    for bp, co, r in zip(spl.bezier_points, pts, radii):
        bp.co = co
        bp.radius = r
        bp.handle_left_type = 'AUTO'
        bp.handle_right_type = 'AUTO'
    cu.bevel_depth = bevel
    cu.bevel_resolution = resolution
    cu.resolution_u = 4
    ob = bpy.data.objects.new(name, cu)
    scn.collection.objects.link(ob)
    ob.data.materials.append(material)
    parts.append(ob)
    return ob

# trunk: gentle lean in X-Y horizontal plane, Z is height
lx, ly = math.cos(lean_dir) * LEAN, math.sin(lean_dir) * LEAN
nseg = 6
tpts = []
for i in range(nseg + 1):
    f = i / nseg
    tpts.append((lx * f * H, ly * f * H, f * H))
tube("Trunk", tpts, [1.3 - 0.5 * i / nseg for i in range(nseg + 1)], bark_m, 0.11, 3)

# ring scars up the trunk
nring = int(H * 2.2)
for i in range(2, nring):
    f = i / nring
    if f > 0.96: break
    x = lx * f * H; y = ly * f * H; z = f * H
    r = 0.11 * (1.3 - 0.5 * f) * 1.04
    bpy.ops.mesh.primitive_torus_add(major_radius=r, minor_radius=r * 0.12,
        major_segments=8, minor_segments=4, location=(x, y, z))
    ring = bpy.context.object
    ring.data.materials.append(ring_m)
    parts.append(ring)

top = Vector(tpts[-1])

# fronds: pinnate, radiating in X-Y plane with pitch in Z
NFR = rng.randint(12, 15)
for j in range(NFR):
    ang = j * math.tau / NFR + rng.uniform(-0.12, 0.12)
    pitch = rng.uniform(0.15, 0.65) if j % 3 else rng.uniform(-0.35, 0.05)  # some droop low
    L = rng.uniform(2.6, 3.4)
    d = Vector((math.cos(ang), math.sin(ang), 0))     # horizontal direction
    rp = []
    seg = 5
    for i in range(seg + 1):
        u = i / seg
        horiz = math.cos(pitch) * L * u
        up = math.sin(pitch) * L * u - u * u * L * 0.5   # increasing droop
        rp.append(top + d * horiz + Vector((0, 0, up)))
    tube("FrondRib%d" % j, [tuple(p) for p in rp], [0.9 - 0.65 * i / seg for i in range(seg + 1)], rib_m, 0.030, 1)
    # leaflets along the rib
    nlf = seg * 4
    for i in range(1, nlf):
        u = i / nlf
        si = min(int(u * seg), seg - 1)
        base = rp[si].lerp(rp[si + 1], (u * seg) % 1.0)
        llen = (0.62 if u < 0.5 else 0.62 - (u - 0.5) * 0.85) * rng.uniform(0.85, 1.1)
        if llen < 0.1: continue
        for s in [-1, 1]:
            side = Vector((-d.y, d.x, 0)) * s
            dirv = (side * 0.7 + Vector((0, 0, -0.9)) + d * 0.3).normalized()
            tip = base + dirv * llen
            w = 0.026
            mesh = bpy.data.meshes.new("lf")
            perp = d * w
            verts = [tuple(base - perp), tuple(base + perp), tuple(tip + perp * 0.3), tuple(tip - perp * 0.3)]
            mesh.from_pydata(verts, [], [(0, 1, 2, 3)])
            mesh.materials.append(leaf_m if (i + j) % 3 else leaf2_m)
            ob = bpy.data.objects.new("Leaflet", mesh)
            scn.collection.objects.link(ob)
            parts.append(ob)

# coconut cluster under the crown
for c in range(rng.randint(3, 6)):
    a = rng.uniform(0, math.tau)
    off = Vector((math.cos(a) * 0.22, math.sin(a) * 0.22, -0.25 - rng.uniform(0, 0.15)))
    bpy.ops.mesh.primitive_uv_sphere_add(radius=rng.uniform(0.11, 0.15), segments=10, ring_count=8,
        location=tuple(top + off))
    nut = bpy.context.object
    nut.scale.z = 1.15
    nut.data.materials.append(coco_m)
    parts.append(nut)

# join all into one mesh for cheap instancing
bpy.ops.object.select_all(action='DESELECT')
for ob in parts:
    ob.select_set(True)
bpy.context.view_layer.objects.active = parts[0]
bpy.ops.object.convert(target='MESH')
bpy.ops.object.join()
bpy.context.object.name = "PalmTree"

bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', export_yup=True,
    export_apply=True, export_materials='EXPORT')
print("PALM-OK", out)
