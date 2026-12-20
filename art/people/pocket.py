"""Track the inserted end of Mali's pencil relative to the moving pocket lip."""
from pathlib import Path
import bpy
import sys
from mathutils import Vector

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0,str(HERE))
from build import Model, load

path = HERE/"alternatives/mali-pocket.glb"
model = Model(path)
body = model.d["meshes"][0]["primitives"][0]
pocket = model.nodes["d_pocket"]["primitives"][0]
indices = model.read(body["indices"]).reshape(-1,3)[5260:5274]
verts = model.read(body["attributes"]["POSITION"])
tip = min(indices.ravel(),key=lambda i:verts[i,1])
lip = model.read(pocket["attributes"]["POSITION"])[-4]
load(path)
scene = bpy.context.scene
rig, = [o for o in scene.objects if o.type=="ARMATURE"]


def locate(name,point):
    obj = bpy.data.objects[name]
    x,y,z = point
    target = Vector((x,-z,y))
    vertex = min(obj.data.vertices,key=lambda v:(obj.matrix_world@v.co-target).length)
    assert (obj.matrix_world@vertex.co-target).length<.0001
    return obj,vertex.index


def sample(pair,deps):
    obj,i = pair
    evaluated = obj.evaluated_get(deps)
    return evaluated.matrix_world@evaluated.data.vertices[i].co


a = locate("mali / character skin",verts[tip])
b = locate("d_pocket",lip)
rig.data.pose_position = "POSE"
rig.animation_data.use_nla = False
for clip in ("Walk","Inspect_Ledger","Idle_Breathe"):
    action = bpy.data.actions[clip]
    rig.animation_data.action = action
    rig.animation_data.action_slot = action.slots[0]
    start,end = map(round,action.frame_range)
    distances = []
    for f in range(start,end+1):
        scene.frame_set(f)
        deps = bpy.context.evaluated_depsgraph_get()
        distances.append((sample(a,deps)-sample(b,deps)).length*1000)
    print("POCKET",clip,len(distances),min(distances),max(distances))
    assert max(distances)<30 and max(distances)-min(distances)<1

