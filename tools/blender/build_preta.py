"""Thai Preta — base-mesh deformation of quaternius modular_men/Casual (CC0).
Continuous weighted vertex remaps preserve topology: elongated legs+neck,
swollen belly blended into torso, gaunt thinned elongated arms, narrow skull,
forward hunch. 2.95m tall, feet at z0, necrotic procedural skin.
Run: blender -b -P build_preta.py -- out.glb"""
import bpy, sys, math
from mathutils import Vector

argv = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
out = argv[0] if argv else "/tmp/preta.glb"

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath='/home/ubuntu/assets_cache/quaternius-showcase/public/glb/modular_men/Casual.glb')

meshes = []
for o in list(bpy.context.scene.objects):
    if o.type == 'MESH' and o.name.startswith('Casual'):
        meshes.append(o)
    elif o.type == 'MESH':
        bpy.data.objects.remove(o, do_unlink=True)

# bake world transforms into mesh data: unparent from the armature, drop skinning
# (the preta is animated procedurally in-game), apply all transforms so local==world
for o in meshes:
    mw = o.matrix_world.copy()
    o.parent = None
    o.matrix_world = mw
    for mod in list(o.modifiers):
        o.modifiers.remove(mod)
for o in list(bpy.context.scene.objects):
    if o.type == 'ARMATURE':
        bpy.data.objects.remove(o, do_unlink=True)
bpy.ops.object.select_all(action='DESELECT')
for o in meshes:
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

def smoothstep(a, b, x):
    if x <= a: return 0.0
    if x >= b: return 1.0
    t = (x-a)/(b-a)
    return t*t*(3-2*t)

# global z references from all body verts
allz = [v.co.z for o in meshes for v in o.data.vertices]
z0, z1 = min(allz), max(allz)
span = z1 - z0
hipz = z0 + span*0.52       # hips slightly above mid in T-pose humanoid
neckz = z0 + span*0.80
bellyz = z0 + span*0.60
shoulderz = z0 + span*0.76

for o in meshes:
    mesh = o.data
    vg = {g.name: g.index for g in o.vertex_groups}
    def wgt(v, names):
        w = 0.0
        for nm in names:
            idx = vg.get(nm)
            if idx is None: continue
            for g in v.groups:
                if g.group == idx:
                    w = max(w, g.weight)
        return w
    for v in mesh.vertices:
        p = v.co.copy()
        z = p.z
        # vertical stretch: legs x1.12 below hip, torso/neck/head x1.5 above — tall gaunt frame
        if z < hipz:
            nz = z0 + (z - z0)*1.12
        else:
            nz = z0 + (hipz - z0)*1.12 + (z - hipz)*1.5
        zrat = (nz - z0) / span  # normalized post-stretch height
        # arm weights
        armw = wgt(v, ['UpperArm.L','LowerArm.L','Hand.L','UpperArm.R','LowerArm.R','Hand.R'])
        handw = wgt(v, ['Hand.L','Hand.R'])
        legw = wgt(v, ['UpperLeg.L','LowerLeg.L','UpperLeg.R','LowerLeg.R','Foot.L','Foot.R'])
        headw = wgt(v, ['Head'])
        # elongated arms outward along x (T-pose), extra-long hands
        px = p.x + math.copysign(0.28*armw + 0.15*handw, p.x) if abs(p.x) > 0.05 else p.x
        # gaunt thinned arms: compress y thickness and z toward shoulder line
        py = p.y * (1 - 0.32*armw)
        pz2 = nz - (nz - shoulderz*1.0) * 0.28 * armw * smoothstep(0.3, 1.0, abs(p.x))
        # thin legs slightly too — emaciated
        if legw > 0.3:
            py *= (1 - 0.15*legw)
        # swollen belly: radial bulge at belly height, core only (|x| small), arms excluded
        coref = max(0.0, 1.0 - abs(p.x)/0.34)
        belly = math.exp(-((z - bellyz)/(span*0.10))**2) * coref * (1 - armw)
        bx = px * (1 + 0.42*belly)
        by = py + math.copysign(abs(py)*(0.75*belly) + 0.10*belly, py) if py != 0 else py + 0.10*belly
        # narrow gaunt skull
        hf = headw * smoothstep(neckz, z1, z)
        bx *= (1 - 0.20*hf)
        by -= by*0.12*hf
        # forward hunch of upper spine
        hunch = 0.16 * smoothstep(bellyz, z1, z)
        v.co = Vector((bx, by - hunch*0.3, pz2))
    mesh.update()

# bake arms-down pose: rotate verts beyond shoulder pivot down ~70 deg (x-z plane rotation about y)
for o in meshes:
    mesh = o.data
    for v in mesh.vertices:
        p = v.co.copy()
        for sgn in [-1, 1]:
            x0 = sgn*0.20
            if sgn*p.x > sgn*x0:
                # weight grows past the shoulder — full rotation beyond x=0.35
                w = smoothstep(0.20, 0.38, abs(p.x))
                if w <= 0: continue
                ang = math.radians(-72)*w
                # pivot at shoulder height
                py0 = 0.0
                pz0 = z0 + (z1-z0)*0.76*1.5  # approx shoulder post-stretch — use shoulderz scaled
                pz0 = shoulderz
                dx = p.x - x0
                dz = p.z - pz0
                ca, sa = math.cos(ang), math.sin(ang)
                # rotate in x-z plane: bringing arm down means +x side rotates z downward
                nx = x0 + dx*ca - dz*sa*sgn
                nz2 = pz0 + dx*sa*sgn + dz*ca
                v.co.x = nx
                v.co.z = nz2
    mesh.update()

# join all casual meshes into one body
bpy.ops.object.select_all(action='DESELECT')
for o in meshes:
    o.select_set(True)
bpy.context.view_layer.objects.active = meshes[0]
bpy.ops.object.join()
body = bpy.context.view_layer.objects.active
body.name = "PretaBody"
mesh = body.data

# normalize: feet at z=0, total height 2.95
zs = [v.co.z for v in mesh.vertices]
lo, hi = min(zs), max(zs)
sc = 2.95/(hi-lo)
for v in mesh.vertices:
    v.co.x *= sc; v.co.y *= sc; v.co.z = (v.co.z-lo)*sc
mesh.update()

# necrotic skin — baked grunge image texture (glTF cannot carry procedural nodes)
import random as _r
_r.seed(42)
SIZE = 256
img = bpy.data.images.new("preta_skin_tex", width=SIZE, height=SIZE)
px = [0.0]*(SIZE*SIZE*4)
# value-noise blotches: dark bruise purple-green over necrotic olive base + vein streaks
import math as _m
def vnoise(x, y, freq, seed):
    xi, yi = int(x*freq), int(y*freq)
    xf, yf = x*freq-xi, y*freq-yi
    def h(ix, iy):
        return (math.sin(ix*127.1+iy*311.7+seed*74.7)*43758.5453) % 1.0
    a,b,c,d = h(xi,yi),h(xi+1,yi),h(xi,yi+1),h(xi+1,yi+1)
    u,v2 = xf*xf*(3-2*xf), yf*yf*(3-2*yf)
    return a+(b-a)*u+(c-a)*v2+(a-b-c+d)*u*v2
for yy in range(SIZE):
    for xx in range(SIZE):
        fx, fy = xx/SIZE, yy/SIZE
        n = 0.55*vnoise(fx,fy,6,1) + 0.30*vnoise(fx,fy,14,2) + 0.15*vnoise(fx,fy,32,3)
        # vein streaks: ridged noise
        vein = abs(vnoise(fx,fy,9,7)-0.5)*2
        vein = max(0.0, 1.0-vein*6.0)
        base = 0.25+0.75*n
        r = 0.30*base*(1-0.5*vein) + 0.10*vein
        g = 0.33*base*(1-0.3*vein) + 0.16*vein
        bch = 0.24*base*(1-0.4*vein) + 0.09*vein
        i=(yy*SIZE+xx)*4
        px[i],px[i+1],px[i+2],px[i+3] = r, g, bch, 1.0
img.pixels = px
m = bpy.data.materials.new("preta_skin")
m.use_nodes = True
nt = m.node_tree
b = nt.nodes["Principled BSDF"]
b.inputs["Roughness"].default_value = 0.92
b.inputs["Metallic"].default_value = 0.0
tn = nt.nodes.new("ShaderNodeTexImage")
tn.image = img
nt.links.new(tn.outputs["Color"], b.inputs["Base Color"])
# cube-project UVs so the texture has coordinates in glTF
bpy.ops.object.select_all(action='DESELECT')
body.select_set(True)
bpy.context.view_layer.objects.active = body
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.cube_project(cube_size=0.6)
bpy.ops.object.mode_set(mode='OBJECT')
mesh.materials.clear()
mesh.materials.append(m)

# sanity checks
tris = len(mesh.polygons)
zs = [v.co.z for v in mesh.vertices]
print("PRETA-CHECK tris:", tris, "zmin:", round(min(zs),3), "height:", round(max(zs)-min(zs),2))

bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', export_yup=True,
    export_apply=True, export_materials='EXPORT', export_skins=True)
print("PRETA-OK", out)
