"""Generic CC0 prop converter: import GLB, normalize to target size, bake flat
materials to vertex colors (single surface), export. 
blender -b -P convert_prop.py -- in.glb out.glb target_height"""
import bpy, sys, mathutils
argv = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
src, out = argv[0], argv[1]
th = float(argv[2]) if len(argv) > 2 else 1.0

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)

ms = [o for o in bpy.context.scene.objects if o.type == 'MESH']
# join all
bpy.ops.object.select_all(action='DESELECT')
for o in ms: o.select_set(True)
bpy.context.view_layer.objects.active = ms[0]
bpy.ops.object.join()
jb = bpy.context.view_layer.objects.active
me = jb.data

# vertex-color bake from flat slot colors
cols = []
for m in me.materials:
    c = (0.5, 0.4, 0.3, 1.0)
    if m and m.use_nodes:
        b = m.node_tree.nodes.get("Principled BSDF")
        if b: c = tuple(b.inputs["Base Color"].default_value)
    cols.append(c)
if len(cols) > 1 or not me.color_attributes:
    ca = me.color_attributes.new(name="Color", type='BYTE_COLOR', domain='CORNER')
    for poly in me.polygons:
        cc = cols[poly.material_index] if poly.material_index < len(cols) else (0.5,0.4,0.3,1)
        cc = (min(1.0,cc[0]*2.2), min(1.0,cc[1]*2.2), min(1.0,cc[2]*2.2), 1.0)
        for li in poly.loop_indices:
            ca.data[li].color = cc
    vmat = bpy.data.materials.new("prop_vcol")
    vmat.use_nodes = True
    vb = vmat.node_tree.nodes["Principled BSDF"]
    vb.inputs["Roughness"].default_value = 0.9
    vc = vmat.node_tree.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = "Color"
    vmat.node_tree.links.new(vc.outputs["Color"], vb.inputs["Base Color"])
    me.materials.clear()
    me.materials.append(vmat)
    for poly in me.polygons: poly.material_index = 0

# normalize: footprint max dimension -> target height along z
zs = []
for v in me.vertices: zs.append(v.co.z)
h = max(zs) - min(zs)
if h > 0.001:
    f = th / h
    for v in me.vertices:
        v.co.x *= f; v.co.y *= f; v.co.z = (v.co.z - min(zs)) * f
me.update()
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', export_yup=True, export_apply=True, export_materials='EXPORT')
print("PROP-OK", out)
