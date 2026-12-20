"""Measure animated head surfaces in body space and relative to the head pivot."""
from pathlib import Path
import json
import bpy

HERE = Path(__file__).resolve().parent
report = {}
for stem in ("player","villager_a","villager_b","villager_c"):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(HERE.parent/"people"/"exports"/(stem+".glb")))
    scene = bpy.context.scene
    rig, = [o for o in scene.objects if o.type == "ARMATURE"]
    action = bpy.data.actions["Walk"]
    rig.animation_data.use_nla = False
    rig.animation_data.action = action
    rig.animation_data.action_slot = action.slots[0]
    start, end = map(round,action.frame_range)
    rows = []
    for frame in range(start,end+1):
        scene.frame_set(frame)
        deps = bpy.context.evaluated_depsgraph_get()
        head = (rig.matrix_world @ rig.pose.bones["head"].matrix).translation
        points = []
        for obj in scene.objects:
            if obj.type != "MESH" or not obj.find_armature():
                continue
            ev = obj.evaluated_get(deps)
            points.extend(ev.matrix_world @ v.co for v in ev.data.vertices)
        top = max(p.z for p in points)
        crown = [p-head for p in points if p.z > top-.09]
        rows.append([top,*head,top-head.z,min(p.x for p in crown),max(p.x for p in crown),
                     min(p.y for p in crown),max(p.y for p in crown)])
    fields = "top x y z rise left right back front".split()
    report[stem] = {k:[round(min(col),5),round(max(col),5)] for k,col in zip(fields,zip(*rows))}
    report[stem]["frames"] = len(rows)
    print("RANGE",stem,report[stem])
(HERE/"fit.json").write_text(json.dumps(report,indent=2)+"\n")
