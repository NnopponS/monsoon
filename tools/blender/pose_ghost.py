"""Pose a rigged ghost FBX arms-down-creepy and export GLB with baked pose.
blender -b -P pose_ghost.py -- name out.glb"""
import bpy, sys, os, math, glob
argv = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
name, out = argv[0], argv[1]
base = f'/home/ubuntu/assets_cache/ghost_pack/{name}'

bpy.ops.wm.read_factory_settings(use_empty=True)
g = glob.glob(os.path.join(base,'rig','SK_*_Default.fbx')) + glob.glob(os.path.join(base,'rig','SK_*_Default.FBX'))
sk = g[0] if g else os.path.join(base, f'SM_{name}_Default.fbx')
bpy.ops.import_scene.fbx(filepath=sk)

arm = None
for o in bpy.context.scene.objects:
    if o.type == 'ARMATURE': arm = o

if arm:
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='POSE')
    for pb in arm.pose.bones:
        ln = pb.name.lower()
        # rotate upper arms down toward the body — creepy dangling arms
        if 'upperarm' in ln or 'shoulder' in ln and 'clavicle' not in ln:
            if 'upperarm' in ln:
                # rotate about the bone's local axes: lower the arm ~62 degrees
                pb.rotation_mode = 'XYZ'
                side = -1 if ln.endswith('_l') or '.l' in ln or 'left' in ln else 1
                pb.rotation_euler[1] = math.radians(58) * (1 if side>0 else -1) * -1
        if 'lowerarm' in ln or 'forearm' in ln:
            pb.rotation_mode = 'XYZ'
            pb.rotation_euler[1] = math.radians(12)
    bpy.ops.object.mode_set(mode='OBJECT')
    # apply pose as rest pose so export carries it regardless of exporter pose handling
    bpy.ops.object.select_all(action='DESELECT')
    arm.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='POSE')
    bpy.ops.pose.select_all(action='SELECT')
    bpy.ops.pose.armature_apply(selected=False)
    bpy.ops.object.mode_set(mode='OBJECT')

# wire _D diffuse textures
texdir = os.path.join(base, 'tex')
def findtex(suffixes):
    for f in os.listdir(texdir):
        for sfx in suffixes:
            if f.endswith(sfx): return os.path.join(texdir,f)
    return None
for o in bpy.context.scene.objects:
    if o.type != 'MESH': continue
    for m in o.data.materials:
        if m is None: continue
        m.use_nodes = True
        b = m.node_tree.nodes.get("Principled BSDF")
        if b is None: continue
        ln2 = (m.name or "").lower()
        part = 'Body'
        if 'hair' in ln2: part='Hair'
        elif 'head' in ln2 or 'face' in ln2: part='Head'
        elif 'back' in ln2: part='Back_Body'
        elif 'costume' in ln2 or 'cloth' in ln2: part='Costume'
        tex = findtex([f'_{part}_D.tga']) or findtex(['_Body_D.tga','_Costume_D.tga']) or findtex(['_D.tga'])
        if tex:
            img = bpy.data.images.load(tex)
            tn = m.node_tree.nodes.new("ShaderNodeTexImage")
            tn.image = img
            m.node_tree.links.new(tn.outputs["Color"], b.inputs["Base Color"])
        b.inputs["Roughness"].default_value = 0.9
        b.inputs["Metallic"].default_value = 0.0

bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', export_yup=True,
    export_apply=False, export_materials='EXPORT', export_skins=True,
    export_image_format='JPEG', export_image_quality=80)
print("POSED-OK", out)
