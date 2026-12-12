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
        if m and m.use_nodes:
            b=m.node_tree.nodes.get("Principled BSDF")
            if b: b.inputs["Roughness"].default_value=0.9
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
# join all meshes into one so the in-game MultiMesh extraction works
bpy.ops.object.select_all(action='DESELECT')
ms=[o for o in bpy.context.scene.objects if o.type=='MESH']
for o in ms: o.select_set(True)
if ms:
    bpy.context.view_layer.objects.active = ms[0]
    bpy.ops.object.join()
# bake the flat slot colors into vertex colors and collapse to one material —
# multimesh instancing can then draw trunk+canopy correctly in a single surface
jb = bpy.context.view_layer.objects.active
me = jb.data
cols = []
for m in me.materials:
    c = (0.2, 0.2, 0.2, 1.0)
    if m and m.use_nodes:
        b = m.node_tree.nodes.get("Principled BSDF")
        if b: c = tuple(b.inputs["Base Color"].default_value)
    cols.append(c)
ca = me.color_attributes.new(name="Color", type='BYTE_COLOR', domain='CORNER')
for poly in me.polygons:
    cc = cols[poly.material_index] if poly.material_index < len(cols) else (0.2,0.2,0.2,1)
    # brighten ~3x: quaternius palette is authored for daylight scenes; our night
    # lighting renders the raw values pitch black
    cc = (min(1.0, cc[0]*3.2), min(1.0, cc[1]*3.2), min(1.0, cc[2]*3.2), 1.0)
    for li in poly.loop_indices:
        ca.data[li].color = cc
vmat = bpy.data.materials.new("tree_vcol")
vmat.use_nodes = True
vb = vmat.node_tree.nodes["Principled BSDF"]
vb.inputs["Roughness"].default_value = 0.92
vc = vmat.node_tree.nodes.new("ShaderNodeVertexColor")
vc.layer_name = "Color"
vmat.node_tree.links.new(vc.outputs["Color"], vb.inputs["Base Color"])
me.materials.clear()
me.materials.append(vmat)
for poly in me.polygons:
    poly.material_index = 0
bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', export_yup=True, export_apply=True, export_materials='EXPORT')
print("TREE-OK", out)
