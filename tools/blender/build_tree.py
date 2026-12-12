"""Broadleaf village tree (rain-tree/mango style) — irregular canopy clumps,
no smooth blobs. Blender Z-up, GLB out. Run: blender -b -P build_tree.py -- out.glb [variant]"""
import bpy, sys, math, random
from mathutils import Vector

argv = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
out = argv[0] if argv else "/home/ubuntu/monsoon_assets/blender/tree.glb"
variant = int(argv[1]) if len(argv) > 1 else 0
rng = random.Random(1138 + variant)

bpy.ops.wm.read_factory_settings(use_empty=True)
scn = bpy.context.scene

def mat(name, rgb, rough=0.9):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1.0)
    b.inputs["Roughness"].default_value = rough
    return m

bark_m = mat("bark", (0.26, 0.20, 0.14))
leaf_m = mat("leaf", (0.13, 0.26, 0.11), 0.85)
leaf2_m = mat("leaf_lit", (0.20, 0.34, 0.14), 0.85)

parts = []
H = rng.uniform(5.0, 7.0)

def tube(name, pts, radii, material, bevel, resolution=2):
    cu = bpy.data.curves.new(name, 'CURVE')
    cu.dimensions = '3D'
    spl = cu.splines.new('BEZIER')
    spl.bezier_points.add(len(pts) - 1)
    for bp, co, r in zip(spl.bezier_points, pts, radii):
        bp.co = co; bp.radius = r
        bp.handle_left_type = 'AUTO'; bp.handle_right_type = 'AUTO'
    cu.bevel_depth = bevel; cu.bevel_resolution = resolution; cu.resolution_u = 3
    ob = bpy.data.objects.new(name, cu)
    scn.collection.objects.link(ob)
    ob.data.materials.append(material)
    parts.append(ob)
    return ob

# trunk with slight lean + 3-4 main branches reaching into canopy clumps
lean = Vector((rng.uniform(-0.08, 0.08), rng.uniform(-0.08, 0.08), 0))
tpts = [(lean.x * f * H, lean.y * f * H, f * H) for f in [0, 0.4, 0.75, 1.0]]
tube("Trunk", tpts, [1.35, 1.1, 0.85, 0.6], bark_m, 0.16, 3)
crown_c = Vector((lean.x * H, lean.y * H, H * 0.92))

clumps = []
NCL = rng.randint(5, 7)
for j in range(NCL):
    ang = j * math.tau / NCL + rng.uniform(-0.3, 0.3)
    rr = rng.uniform(1.5, 2.9)
    cc = crown_c + Vector((math.cos(ang) * rr, math.sin(ang) * rr, rng.uniform(0.3, 1.6)))
    clumps.append(cc)
    # branch from trunk to clump
    mid = crown_c.lerp(cc, 0.45) + Vector((0, 0, 0.3))
    tube("Branch%d" % j, [tuple(crown_c * 0.75), tuple(mid), tuple(cc)],
         [0.5, 0.35, 0.2], bark_m, 0.09, 2)

# canopy clumps: ico spheres displaced by per-vertex noise — irregular silhouette
def noisy_clump(center, base_r, material, seed):
    r2 = random.Random(seed)
    bpy.ops.mesh.primitive_ico_sphere_add(radius=base_r, subdivisions=3, location=tuple(center))
    ob = bpy.context.object
    for v in ob.data.vertices:
        n = v.co.normalized()
        d = 1.0 + (r2.random() - 0.5) * 0.7 + 0.22 * math.sin(v.co.x * 4.1 + v.co.z * 3.3)
        v.co = v.co * d
        # flatten bottom slightly so clumps sit on branches
        if v.co.z < -base_r * 0.4: v.co.z *= 0.6
    ob.data.materials.append(material)
    parts.append(ob)

for j, cc in enumerate(clumps):
    noisy_clump(cc, rng.uniform(0.8, 1.25), leaf_m if j % 3 else leaf2_m, 31 + j * 7 + variant)
# top cap clump
noisy_clump(crown_c + Vector((0, 0, 2.1)), rng.uniform(1.0, 1.4), leaf2_m, 99 + variant)

bpy.ops.object.select_all(action='DESELECT')
for ob in parts: ob.select_set(True)
bpy.context.view_layer.objects.active = parts[0]
bpy.ops.object.convert(target='MESH')
bpy.ops.object.join()
bpy.context.object.name = "BroadleafTree"

bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', export_yup=True,
    export_apply=True, export_materials='EXPORT')
print("TREE-OK", out)
