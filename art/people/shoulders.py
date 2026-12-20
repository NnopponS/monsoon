"""Compare Mali's shoulders at maximum wrist travel for two original motions."""
from pathlib import Path
import sys
import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0,str(HERE.parent))
from compare import render_scene

for clip in ("Inspect_Ledger","Walk"):
    for label,path in (("source",HERE.parents[1]/"assets/models/characters/mali.glb"),
                       ("candidate",(HERE/"alternatives/mali-pocket.glb" if "refit" in sys.argv else HERE/"exports/mali.glb"))):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=str(path))
        scene = bpy.context.scene
        rig, = [o for o in scene.objects if o.type=="ARMATURE"]
        action = bpy.data.actions[clip]
        rig.animation_data.use_nla = False
        rig.animation_data.action = action
        rig.animation_data.action_slot = action.slots[0]
        if label=="source":
            start,end = map(round,action.frame_range)
            scores = []
            for f in range(start,end+1):
                scene.frame_set(f)
                travel = sum((rig.pose.bones[n].head-rig.data.bones[n].head_local).length
                             for n in ("wrist_L","wrist_R"))
                scores.append((travel,f))
            score,peak = max(scores)
            scene.frame_set(peak)
            origin = rig.matrix_world @ rig.pose.bones["neck"].head
            frame = origin-Vector((0,0,.135)),.84
            print("SHOULDER",clip,peak,score,flush=True)
        scene.frame_set(peak)
        if label=="candidate" and "refit" in sys.argv:
            label="refit"
        render_scene((-.44,1,.14),HERE/(clip+"-"+label+".png"),frame)
