"""Re-tint quaternius CommonTree (CC0) to dark rainy-night Thai broadleaf,
strip to trunk+canopy, export. blender -b -P retint_tree.py -- in.glb out.glb"""
import bpy, sys
argv = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
src, out = argv[0], argv[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
for o in bpy.context.scene.objects:
    if o.type != 'MESH': continue
    for m in o.data.materials:
        if m is None or not m.use_nodes: continue
        b = m.node_tree.nodes.get("Principled BSDF")
        if b is None: continue
        nm = (m.name or "").lower()
        c = b.inputs["Base Color"].default_value
        if 'leaf' in nm or 'leaves' in nm or (c[1] > c[0] and c[1] > 0.2):
            # canopy: dark muted monsoon green
            b.inputs["Base Color"].default_value = (0.10, 0.16, 0.09, 1.0)
        elif 'trunk' in nm or 'bark' in nm or 'wood' in nm:
            b.inputs["Base Color"].default_value = (0.16, 0.12, 0.09, 1.0)
        b.inputs["Roughness"].default_value = 0.9
        b.inputs["Metallic"].default_value = 0.0
    # normalize scale: aim tree height ~6-8m
bpy.ops.object.select_all(action='SELECT')
# measure
import mathutils
zs=[]
for o in bpy.context.scene.objects:
    if o.type=='MESH':
        for v in o.bound_box:
            zs.append((o.matrix_world @ mathutils.Vector(v)).z)
if zs:
    h=max(zs)-min(zs)
    if h>0.1:
        f=7.0/h
        for o in bpy.context.scene.objects:
            if o.type=='MESH': o.scale=(o.scale[0]*f,o.scale[1]*f,o.scale[2]*f)
bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', export_yup=True, export_apply=True, export_materials='EXPORT')
print("TREE-OK", out)
