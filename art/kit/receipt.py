"""Seat a temporary receipt proxy on the staged sack at the original socket."""
from pathlib import Path
import sys
import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0,str(HERE))
from build import check, block, surface, glb, stats
from compare import render_scene

folder = HERE/"alternatives"
target = folder/"rice.glb"
master = target.with_suffix(".blend")


def load(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(path))
    check("rice")
    return bpy.data.objects["RiceSack"],bpy.data.objects["ReceiptSocket"]


def inspect(sack,socket):
    assert abs(socket.matrix_world.to_euler().z-.19)<1e-5
    gaps = []
    for i in range(-5,6):
        for j in range(-5,6):
            bottom = socket.matrix_world@Vector((i*.031,j*.021,-.007))
            origin = sack.matrix_world.inverted()@(bottom+Vector((0,0,.03)))
            hit,p,_,_ = sack.ray_cast(origin,Vector((0,0,-1)))
            assert hit
            gaps.append((bottom.z-(sack.matrix_world@p).z)*1000)
    print("RECEIPT",len(gaps),min(gaps),max(gaps))
    return gaps


sack,socket = load(HERE/"exports/rice.glb")
assert min(inspect(sack,socket))<-1.99
if not master.exists() and not target.exists():
    for v in sack.data.vertices:
        if v.co.z>.24:
            v.co.z = .298
    sack.data.update()
    bpy.context.view_layer.update()
    assert max(map(abs,inspect(sack,socket)))<.01
    bpy.ops.wm.save_as_mainfile(filepath=str(master))
    bpy.ops.export_scene.gltf(filepath=str(target),export_format="GLB")
assert master.exists()
sack,socket = load(target)
assert max(map(abs,inspect(sack,socket)))<.01
assert stats(glb(target))==stats(glb(HERE/"exports/rice.glb"))
block(socket,"ReviewProxy",(0,0,0),(.31,.014,.21),surface("Paper",(.7,.63,.43),0,.95),0)
render_scene((.4,-1,.62),folder/"receipt.png",(Vector((0,0,.20)),1.02))
