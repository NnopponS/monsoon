"""Villager body variants deformed from player.glb — same armature/weights, anims stay valid.
villager_a: heavyset short. villager_b: tall thin. villager_c: small elderly stoop."""
import bpy, sys
from mathutils import Vector

SRC="/home/ubuntu/tools/monsoon/assets/models/characters/player.glb"
OUT="/home/ubuntu/tools/monsoon/assets/models/characters/villager_%s.glb"

def load():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=SRC)
    meshes=[o for o in bpy.context.scene.objects if o.type=='MESH']
    return meshes

def deform(me, fn):
    for v in me.data.vertices:
        w=fn(v.co.copy())
        v.co=w

def variant_a(v):
    # heavyset: belly/chest x,y widen in torso band, shorter overall
    x,y,z=v.x,v.y,v.z
    torso=0.0
    if 0.9<z<1.45:
        torso=1.0-((z-1.17)/0.28)**2
        x*=1.0+0.30*torso
        y*=1.0+0.45*torso  # belly forward
    elif z<0.9:
        x*=1.08
    z*=0.94
    return Vector((x,y,z))

def variant_b(v):
    # tall thin: narrow xy, stretched z, long arms
    x,y,z=v.x,v.y,v.z
    x*=0.88; y*=0.85
    z*=1.06
    if abs(x)>0.2:  # arms outward already in T/A pose — lengthen slightly
        x*=1.06
    return Vector((x,y,z))

def variant_c(v):
    # small elderly: shorter, slight head-forward stoop baked into upper spine verts
    x,y,z=v.x,v.y,v.z
    z*=0.90
    if z>1.0:
        f=min(1.0,(z-1.0)/0.6)
        y+=0.10*f  # forward hunch in bind pose
    if z>1.5:  # head slightly larger proportionally
        x*=1.05; y*=1.05
    return Vector((x,y,z))

for tag,fn in [("a",variant_a),("b",variant_b),("c",variant_c)]:
    meshes=load()
    for me in meshes:
        # apply deform in object local space (mesh is skinned; armature does the rest)
        deform(me,fn)
    bpy.ops.export_scene.gltf(filepath=OUT%tag, export_format='GLB', export_yup=True, export_apply=False, export_animations=True, export_skins=True)
    print("villager_%s exported"%tag)
