import bpy, sys, math
argv = sys.argv[sys.argv.index("--")+1:]
glb, png = argv[0], argv[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
scn = bpy.context.scene
# frame all objects
zs = [ob for ob in scn.objects if ob.type == 'MESH']
import mathutils
mn = mathutils.Vector((1e9,)*3); mx = mathutils.Vector((-1e9,)*3)
for ob in zs:
    for corner in ob.bound_box:
        w = ob.matrix_world @ mathutils.Vector(corner)
        mn = mathutils.Vector(map(min, mn, w)); mx = mathutils.Vector(map(max, mx, w))
c = (mn + mx) / 2; size = max((mx - mn).length, 1)
bpy.ops.object.camera_add(location=(c.x + size*0.9, c.y + size*0.45, c.z + size*0.9))
cam = bpy.context.object
d = c - cam.location
cam.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
scn.camera = cam
bpy.ops.object.light_add(type='SUN', location=(c.x, c.y + size, c.z))
sun = bpy.context.object; sun.rotation_euler = (0.7, 0.2, 0.4); sun.data.energy = 3.5
w = bpy.data.worlds.new("w"); scn.world = w
w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (0.7, 0.75, 0.8, 1)
w.node_tree.nodes["Background"].inputs[1].default_value = 1.0
scn.render.engine = 'BLENDER_EEVEE_NEXT'
scn.render.resolution_x = 640; scn.render.resolution_y = 720
scn.render.filepath = png
bpy.ops.render.render(write_still=True)
print("RENDER-OK")
