"""Convert rigged Thai ghost FBX (user-provided pack) to game-ready GLB:
import SK fbx, wire C textures as base color, decimate-runaway meshes, export.
blender -b -P convert_ghost.py -- name out.glb"""
import bpy, sys, os
argv = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
name, out = argv[0], argv[1]
base = f'/home/ubuntu/assets_cache/ghost_pack/{name}'

bpy.ops.wm.read_factory_settings(use_empty=True)
sk = os.path.join(base, 'rig', f'SK_{name}_Default.fbx')
if not os.path.exists(sk):
    import glob
    g = glob.glob(os.path.join(base, 'rig', 'SK_*_Default.fbx')) + glob.glob(os.path.join(base, 'rig', 'SK_*_Default.FBX'))
    if g: sk = g[0]
if not os.path.exists(sk):
    # try capital FBX or SM fallback
    for cand in [os.path.join(base,'rig',f'SK_{name}_Default.FBX'), os.path.join(base,f'SM_{name}_Default.fbx'), os.path.join(base,f'SM_{name}_Default.FBX')]:
        if os.path.exists(cand): sk=cand; break
bpy.ops.import_scene.fbx(filepath=sk)

texdir = os.path.join(base, 'tex')
def findtex(suffix):
    for f in os.listdir(texdir):
        if f.endswith(suffix): return os.path.join(texdir,f)
    return None

# wire base-color textures per material name heuristics
for o in bpy.context.scene.objects:
    if o.type != 'MESH': continue
    for m in o.data.materials:
        if m is None: continue
        m.use_nodes = True
        b = m.node_tree.nodes.get("Principled BSDF")
        if b is None: continue
        ln = (m.name or "").lower()
        part = 'Body'
        if 'hair' in ln: part='Hair'
        elif 'head' in ln or 'face' in ln: part='Head'
        elif 'back' in ln: part='Back_Body'
        tex = findtex(f'_{part}_D.tga') or findtex('_Body_D.tga') or findtex('_D.tga')
        if tex:
            img = bpy.data.images.load(tex)
            tn = m.node_tree.nodes.new("ShaderNodeTexImage")
            tn.image = img
            m.node_tree.links.new(tn.outputs["Color"], b.inputs["Base Color"])
        b.inputs["Roughness"].default_value = 0.9
        b.inputs["Metallic"].default_value = 0.0

# report sizes
tot=0
for o in bpy.context.scene.objects:
    if o.type=='MESH':
        tot+=len(o.data.polygons)
        print("MESH", o.name, len(o.data.vertices), "verts")
print("TOTAL-POLY", tot)

# normalize height to ~2.2m standing (ghosts hover/scale in-engine anyway)
import mathutils
zs=[]
for o in bpy.context.scene.objects:
    if o.type=='MESH':
        for c in o.bound_box:
            w=o.matrix_world@mathutils.Vector(c)
            zs.append(w.z)
if zs:
    h=max(zs)-min(zs)
    print("SRC-HEIGHT", round(h,2))
    if h>3.5 or h<1.0:
        f=2.2/h
        for o in bpy.context.scene.objects:
            o.scale=(o.scale[0]*f,o.scale[1]*f,o.scale[2]*f)

bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', export_yup=True,
    export_apply=False, export_materials='EXPORT', export_skins=True,
    export_image_format='JPEG', export_image_quality=80)
print("GHOST-OK", out)
