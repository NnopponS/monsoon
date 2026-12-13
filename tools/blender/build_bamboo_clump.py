"""Bamboo clump: ring of tilted culms from the CC0 single, plus procedural leaf sprays at tops."""
import bpy, math, random
from mathutils import Vector

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath="/home/ubuntu/tools/monsoon/assets/models/props/cc0_bamboo.glb")
base=[o for o in bpy.context.scene.objects if o.type=='MESH']
rnd=random.Random(41)

# normalize base into one mesh
bpy.ops.object.select_all(action='DESELECT')
for o in base: o.select_set(True)
bpy.context.view_layer.objects.active=base[0]
if len(base)>1: bpy.ops.object.join()
src=bpy.context.object
src.data.materials.clear()
culm_mat=bpy.data.materials.new("culm"); culm_mat.use_nodes=True
cb=culm_mat.node_tree.nodes["Principled BSDF"]
cb.inputs["Base Color"].default_value=(0.28,0.38,0.15,1)
cb.inputs["Roughness"].default_value=0.8
src.data.materials.append(culm_mat)

# gather template mesh data
import bmesh
def mesh_copy(obj):
    me=obj.data.copy()
    return me

clump_objs=[]
positions=[]
n_culms=6
for i in range(n_culms):
    ang=i/n_culms*math.tau+rnd.uniform(-0.2,0.2)
    r=rnd.uniform(0.15,0.55)
    h=rnd.uniform(3.2,5.0)
    tilt=rnd.uniform(0.03,0.14)
    dup=src.copy()
    dup.data=src.data.copy()
    bpy.context.collection.objects.link(dup)
    # scale z to height (src is 4.5 tall)
    zs=h/4.5
    dup.scale=(zs*0.9,zs*0.9,zs)
    dup.rotation_euler=(tilt*math.cos(ang),tilt*math.sin(ang),0)
    dup.location=(math.cos(ang)*r,math.sin(ang)*r,0)
    positions.append((dup.location.copy(),h,ang,tilt))
    clump_objs.append(dup)
# remove original template
bpy.data.objects.remove(src,do_unlink=True)

# leaf sprays: instance CC0 Bamboo_1 leaf cluster at each culm top
bpy.ops.import_scene.gltf(filepath="/home/ubuntu/assets_cache/quaternius-showcase/public/glb/crops_pack/Bamboo_1.glb")
leaf_src=[o for o in bpy.context.scene.objects if o.type=='MESH' and o not in clump_objs]
bpy.ops.object.select_all(action='DESELECT')
for o in leaf_src: o.select_set(True)
bpy.context.view_layer.objects.active=leaf_src[0]
if len(leaf_src)>1: bpy.ops.object.join()
ltmpl=bpy.context.object
# normalize leaf cluster size: measure, scale so height ~1.6m
bpy.context.view_layer.update()
ls=max((ltmpl.matrix_world@Vector(c)).z for c in ltmpl.bound_box)-min((ltmpl.matrix_world@Vector(c)).z for c in ltmpl.bound_box)
if ls<1e-6: ls=1
lscale=1.7/ls
leaf_objs=[]
for loc,h,ang,tilt in positions:
    for k in range(2):
        ld=ltmpl.copy(); ld.data=ltmpl.data.copy()
        bpy.context.collection.objects.link(ld)
        ld.rotation_euler=(rnd.uniform(-0.15,0.15),rnd.uniform(-0.15,0.15),rnd.uniform(0,6.28))
        sc2=lscale*rnd.uniform(0.8,1.15)
        ld.scale=(sc2,sc2,sc2)
        ld.location=(loc.x+rnd.uniform(-0.1,0.1),loc.y+rnd.uniform(-0.1,0.1),h*0.92-k*0.6)
        leaf_objs.append(ld)
bpy.data.objects.remove(ltmpl,do_unlink=True)

# join everything
bpy.ops.object.select_all(action='SELECT')
bpy.context.view_layer.objects.active=clump_objs[0]
bpy.ops.object.join()
bpy.ops.export_scene.gltf(filepath="/home/ubuntu/tools/monsoon/assets/models/props/cc0_bamboo.glb",export_format='GLB',export_yup=True,export_apply=True)
print("bamboo clump exported")
