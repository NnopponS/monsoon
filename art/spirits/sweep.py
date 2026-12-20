"""Static Blender studies of the procedural warning and sweep in ch1_boatman_visual.gd."""
from pathlib import Path
from math import pi,sin
import sys
import bpy
from mathutils import Matrix,Vector

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0,str(HERE.parent))
from check_models import glb
from compare import render_scene

path = HERE/"exports/boat_hauler.glb"
nodes = glb(path)["nodes"]
basis = Matrix.Rotation(pi/2,4,"X")
crew = Matrix.Translation((0,-.024,0)) @ Matrix.Rotation(pi,4,"Y")


def smooth(t):
    u = max(0,min(1,t))
    return u*u*(3-2*u)


def parameters(t):
    w = 1-smooth(t/.65)
    pull = sin(t*pi)
    bow = .18+.40*smooth(t/.6)
    twist = -.55+.94*t
    angles = {
        "spine":(-bow*.45,twist*.30,w*.09),"chest":(-bow*.55,twist*.70,w*.07),
        "neck":(-.20,0,.04),"head":(-.23+w*.23,-twist*.45,-w*.10),
        "arm_L":(.39+w*.34+pull*.36,-.08,.15+w*.06),"elbow_L":(.56+w*.36,-.06,.12),
        "wrist_L":(-.27,0,.09),"arm_R":(.68+w*1.08+pull*.35,.04,-.17),
        "elbow_R":(.44+w*.61,.08,-.10),"wrist_R":(-.21,0,-.12),
        "thigh_L":(.23,0,-.09),"knee_L":(-.35,0,0),"ankle_L":(.12,0,0),
        "thigh_R":(-.14,0,.13),"knee_R":(-.11,0,0),"ankle_R":(.25,0,0)}
    return angles,.28+3.92*t,.70-.34*t+.13*pull


def pose(angles):
    rig, = [o for o in bpy.context.scene.objects if o.type=="ARMATURE"]
    rig.animation_data_clear()
    joints = {}
    def visit(index,rest,posed):
        n = nodes[index]
        assert not set(n).intersection(("rotation","scale","matrix"))
        name = n["name"]
        move = Matrix.Translation(n.get("translation",(0,0,0)))
        rest = rest@move
        x,y,z = angles.get(name,(0,0,0))
        posed = posed@move@Matrix.Rotation(y,4,"Y")@Matrix.Rotation(x,4,"X")@Matrix.Rotation(z,4,"Z")
        if name in rig.pose.bones:
            bone = rig.pose.bones[name]
            delta = basis@crew@posed@rest.inverted()@basis.inverted()
            bone.matrix = rig.matrix_world.inverted()@delta@rig.matrix_world@bone.bone.matrix_local
            bpy.context.view_layer.update()
            joints[name] = crew@posed
            assert (rig.matrix_world@bone.head-basis@joints[name].translation).length<.0001
        for child in n.get("children",[]):
            visit(child,rest,posed)
    visit(0,Matrix.Identity(4),Matrix.Identity(4))
    assert angles.keys()<=joints.keys()
    return [joints["wrist_"+s]@Vector((dx,-.073,-.005)) for s,dx in (("R",-.015),("L",.015))]


def curve(grips,front,rise):
    points = []
    for sign,hand in zip((-1,1),grips):
        row = []
        bottom = Vector((sign*.82,rise+.08*sign,front))
        for i in range(25):
            q = i/24
            p = hand.lerp(bottom,q)
            p.x = hand.x+(sign*.82-hand.x)*sin(q*pi*.5)
            p.y = max(.034,p.y-(.21+.44*max(0,front-.8)/4.2)*sin(q*pi))
            p.z += .10*sin(q*pi)
            row.append(p)
        if sign<0:
            points.extend(row)
            for i in range(1,17):
                q = i/16
                points.append(Vector((-.82+1.64*q,max(.04,rise-.08+.16*q-.14*sin(q*pi)),front+.13*sin(q*pi))))
        else:
            points.extend(reversed(row[:-1]))
    for _ in range(4):
        points = [points[0]]+[a*.24+b*.52+c*.24 for a,b,c in zip(points,points[1:],points[2:])]+[points[-1]]
    assert len(points)==65 and points[0]==grips[0] and points[-1]==grips[1]
    data = bpy.data.curves.new("Study only","CURVE")
    data.dimensions = "3D"
    data.bevel_depth = .029
    data.bevel_resolution = 2
    spline = data.splines.new("POLY")
    spline.points.add(len(points)-1)
    for p,v in zip(spline.points,points):
        p.co = (*(basis@v),1)
    obj = bpy.data.objects.new("Bight",data)
    bpy.context.collection.objects.link(obj)
    mat = bpy.data.materials.new("Wet rope")
    mat.diffuse_color = (.023,.018,.012,1)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (.034,.025,.015,1)
    shader.inputs["Roughness"].default_value = .42
    data.materials.append(mat)
    return max(p.z for p in points)


for label,t in (("warning",0),("sweep",.5),("reach",1)):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(path))
    angles,front,rise = parameters(t)
    grips = pose(angles)
    reach = curve(grips,front,rise)
    print("HAULER",label,front,reach,grips,flush=True)
    render_scene((.47,-1,.36),HERE/(label+".png"),(Vector((0,-1.88,.81)),4.15))
