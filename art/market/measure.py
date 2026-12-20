import bpy
from mathutils import Vector
for stem in ("chilis","driedfish","herbs","basket","goods_bag","flowers","kite","incense"):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath="assets/models/props/"+stem+".glb")
    for o in bpy.context.scene.objects:
        if o.type!="MESH":continue
        m=o.data
        for i,mat in enumerate(m.materials):
            pts=[o.matrix_world@m.vertices[j].co for f in m.polygons if f.material_index==i for j in f.vertices]
            print("DATA",stem,o.name,mat.name,len(pts)//3,[(round(min(a),4),round(max(a),4)) for a in zip(*pts)])
import sys
from pathlib import Path
sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).resolve().parent))
from produce import pieces
for name in ("chilis","driedfish","herbs"):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath="assets/models/props/"+name+".glb")
    for label, points, low, high in pieces(bpy.context.scene.objects[0]):
        print("PART", name, label, len(points), [round(v*1000,1) for v in low], [round(v*1000,1) for v in high])
