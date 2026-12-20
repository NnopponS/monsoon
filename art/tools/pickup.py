"""Opening scene static and scripted pickup checks, in Blender axes."""
from pathlib import Path
import sys
sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).resolve().parent))
from cloth import HERE,bpy,pose,fitted,pivot,offset,Matrix,Vector,radians,tree,load,fabric,fringe
from math import cos,pi
from mathutils import Quaternion


def placed(name,xyz,yaw):
    load(HERE/"exports"/(name+".glb"))
    matrix = Matrix.Translation(xyz) @ Matrix.Rotation(yaw,4,"Z")
    return [tree(o,matrix) for o in bpy.context.scene.objects if o.type=="MESH"]


fixed = {
    "room":placed("room_set",(0,0,0),0),
    "open":placed("wet_packet_open",(-.34,-.07,.78),.1396263),
    "closed":placed("wet_packet_closed",(-.34,-.07,.78),.1396263),
    "fon":placed("fon_cassette",(-.14,-.14,.781),-.1919862),
    "blank":placed("unlabelled_cassette",(.035,-.15,.781),.1570796),
    "cloth":[fabric,fringe],
}
if '--desk-fit' in sys.argv:
    packet = Matrix.Translation((-.34,-.074,.7746225)) @ Quaternion((.9999373,.01033902,-.00430023,0)).to_matrix().to_4x4() @ Matrix.Rotation(.1396263,4,'Z')
    for state in ('open','closed'):
        load(HERE/'exports'/('wet_packet_'+state+'.glb'))
        fixed[state] = [tree(o,packet) for o in bpy.context.scene.objects if o.type=='MESH']
    fixed['fon'] = placed('fon_cassette',(-.14,-.14,.780005),-.1919862)
    fixed['blank'] = placed('unlabelled_cassette',(.035,-.15,.780005),.1570796)
load(HERE/"alternatives/reel_recorder.glb")
items = [(o,Matrix.Translation((0,0,.049)) @ Matrix.Rotation(-1.570796,4,"X")) for o in bpy.context.scene.objects if o.type=="MESH"]
bpy.ops.object.select_all(action="DESELECT")
bpy.ops.import_scene.gltf(filepath=str(HERE/"exports/owner_mark.glb"))
items.extend((o,Matrix.Translation((.09,.079,.11))) for o in bpy.context.selected_objects if o.type=="MESH")
parent = Matrix.Translation(pivot) @ Matrix.Rotation(radians(3),4,"Z")
for label,start in [("baseline",parent),("tilted",fitted @ pose.inverted() @ parent)]:
    # Godot YXZ becomes ZXY after remapping (x,y,z) to (x,-z,y).
    angles = start.to_euler("ZXY")
    failures = []
    for frame in [i/10 for i in range(150)] + list(range(15,121)):
        t = frame/120
        r = angles.copy()
        r.x -= .32*t
        origin = start.translation + Vector((.035,-.24,.26))*(.5-.5*cos(pi*t))
        matrix = Matrix.Translation(origin) @ r.to_matrix().to_4x4()
        moving = [tree(o,matrix @ local) for o,local in items]
        counts = {name:sum(len(s.overlap(m)) for s in surfaces for m in moving)
                  for name,surfaces in fixed.items()}
        if any(counts.values()):
            failures.append((frame,counts))
    print("SCENE",label,len(failures),failures[:1],failures[-1:])

    if label=="tilted": assert not failures, failures[:2]
