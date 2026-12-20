import sys
"""Trace normalized reference pixels in the matched shoulders study to evaluated meshes."""
from pathlib import Path
import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
for clip,peak,points in (("Walk",19,[(247,20),(276,382),(275,380),(271,380),(374,304),(363,445),(362,442)]),
                         ("Inspect_Ledger",31,[(353,300),(344,302),(359,311),(371,300),(273,381)])):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str((HERE/"alternatives/mali-pocket.glb" if "refit" in sys.argv else HERE/"exports/mali.glb")))
    scene = bpy.context.scene
    rig, = [o for o in scene.objects if o.type=="ARMATURE"]
    rig.animation_data.use_nla = False
    action = bpy.data.actions[clip]
    rig.animation_data.action = action
    rig.animation_data.action_slot = action.slots[0]
    scene.frame_set(peak)
    centre = rig.matrix_world @ rig.pose.bones["neck"].head-Vector((0,0,.135))
    direction = Vector((-.44,1,.14)).normalized()
    rotation = (-direction).to_track_quat("-Z","Y")
    deps = bpy.context.evaluated_depsgraph_get()
    for x,y in points:
        origin = centre+direction*2.52+rotation@Vector(((x-250)*.84/500,(250-y)*.84/500,0))
        hit,pos,normal,i,obj,_ = scene.ray_cast(deps,origin,-direction)
        if hit:
            mesh = obj.evaluated_get(deps).data
            mat = mesh.materials[mesh.polygons[i].material_index]
            print("PIXEL",clip,x,y,obj.name,mat.name,i,round(normal.dot(direction),3))
        else:
            print("PIXEL",clip,x,y,"background")

