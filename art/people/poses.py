"""Sample motion in imported GLBs with no runtime writes."""
from pathlib import Path
import json
import math
import sys
import bpy

HERE = Path(__file__).resolve().parent


def sample(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(path))
    scene = bpy.context.scene
    rig, = [o for o in scene.objects if o.type=="ARMATURE"]
    anim = rig.animation_data
    anim.use_nla = False
    poses = {}
    heights = {}
    extents = {}
    for name in ("Idle_Breathe","Inspect_Ledger","Walk"):
        action = bpy.data.actions[name]
        anim.action = action
        anim.action_slot = action.slots[0]
        start,end = map(round,action.frame_range)
        hs = []
        sizes = []
        for frame in range(start,end+1):
            scene.frame_set(frame)
            bones = {b.name:rig.matrix_world@b.matrix for b in rig.pose.bones}
            poses[name,frame] = bones
            hs.append(bones["head"].translation.z)
            if frame in (start,(start+end)//2,end):
                deps = bpy.context.evaluated_depsgraph_get()
                points = []
                for obj in scene.objects:
                    if obj.type!="MESH" or not obj.find_armature():
                        continue
                    ev = obj.evaluated_get(deps)
                    points.extend(ev.matrix_world@v.co for v in ev.data.vertices)
                if not points or not all(math.isfinite(c) for p in points for c in p):
                    raise ValueError(f"{path} {name} {frame} skin missing or invalid")
                sizes.append([max(axis)-min(axis) for axis in zip(*points)])
        heights[name] = [min(hs),max(hs)]
        extents[name] = sizes
    return poses,heights,extents


options = "options" in sys.argv
results = {}
for stem in ("mali","player","villager_a","villager_b","villager_c","party_aom","party_ek","party_khim"):
    source, = (HERE.parents[1]/"assets").rglob(stem+".glb")
    before,_,bounds = sample(source)
    target = HERE/"exports"/source.name
    if options:
        name = "mali-pocket" if stem=="mali" else stem+"-hands" if stem.startswith(("player","villager")) else stem
        target = HERE/"alternatives"/(name+".glb")
    after,heights,edited = sample(target)
    assert before.keys()==after.keys()
    worst = 0.
    for key,pose in before.items():
        assert pose.keys()==after[key].keys() and len(pose)==19
        for bone,mat in pose.items():
            diff = mat-after[key][bone]
            worst = max(worst,max(abs(c) for row in diff for c in row))
    assert worst<.001,(stem,worst)
    for clip,sizes in bounds.items():
        for a,b in zip(sizes,edited[clip]):
            assert all(.7<u/v<1.35 for u,v in zip(a,b)),(stem,clip,a,b)
    results[stem] = dict(frames=len(before),max_error=worst,head_height=heights,
                         source_sizes=bounds,staged_sizes=edited)
    print("POSE",stem,len(before),worst)
    with (HERE/"TTD.md").open("a",encoding="utf8") as log:
        log.write(f"\n- {target.parent.name} P12 {stem} sampled {len(before)} frames. Worst bone matrix delta {worst:.6g}. Nine skinned extent samples passed.\n")
(HERE/("pose-options.json" if options else "pose-report.json")).write_text(json.dumps(results,indent=2)+"\n")
