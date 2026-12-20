"""Produce a disposable, skinned Stepsire near-view test outside the staged inventory."""
from pathlib import Path
import sys
import tempfile
import struct
import bpy
import bmesh

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0,str(HERE.parent))
from compare import capture
from check_models import glb, issues, stats

source = HERE/"exports/g03_drowned_stepsire.glb"
ratios = {"SM_Body":.415,"SM_Hair":.36,"SM_Shirt":.45,"SM_Pants":.4,
          "Hand painted bindings":.8,"SM_Acc_Necklace":.22,"SM_Acc_ArmBand":.26}


def load(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(path))
    meshes = [o for o in bpy.context.scene.objects if o.type=="MESH" and o.find_armature()]
    assert len(meshes)==10
    for o in meshes:
        assert all(sum(g.weight for g in v.groups)>.999 for v in o.data.vertices),o.name
    return meshes


def textures(path, doc):
    data = path.read_bytes()
    base = 28 + struct.unpack_from("<I",data,12)[0]
    result = {}
    for material in doc["materials"]:
        slot = material.get("pbrMetallicRoughness",{}).get("baseColorTexture")
        if slot is None:
            continue
        image = doc["images"][doc["textures"][slot["index"]]["source"]]
        view = doc["bufferViews"][image["bufferView"]]
        start = base+view.get("byteOffset",0)
        result[material["name"]] = data[start:start+view["byteLength"]]
    return result


def trial(folder,save=False):
    objects = load(source)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
        obj.find_armature().select_set(True)
        if obj.data.shape_keys:
            raise ValueError("Preserve morphs on "+obj.name)
        # Imported corner splits turn into open cracks during independent collapse.
        # Keep UVs on face loops and reconnect only coincident positions.
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=1e-6)
        bm.to_mesh(obj.data)
        bm.free()
        obj.data.update()
        mod = obj.modifiers.new("NearView","DECIMATE")
        mod.ratio = ratios.get(obj.name,.29)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_move_to_index(modifier=mod.name,index=0)
        bpy.ops.object.modifier_apply(modifier=mod.name)
    target = folder/"stepsire-near.glb"
    if save:
        bpy.ops.wm.save_as_mainfile(filepath=str(target.with_suffix(".blend")))
    bpy.ops.export_scene.gltf(filepath=str(target),export_format="GLB",use_selection=True)
    before, after = glb(source), glb(target)
    # The staged file embeds identical JPEGs for cloth and body. Require exact bytes
    # at every material before accepting the exporter sharing that image.
    original = textures(source,before)
    assert len(original)==4 and len(set(original.values()))==3
    assert original==textures(target,after), "Embedded material image bytes changed"
    problems = [e for e in issues(before,after) if e!="fewer images"]
    print("NEAR",stats(after),problems,flush=True)
    if problems:
        raise ValueError(problems)
    load(target)
    assert stats(after)[0]<=24000
    for angle,direction in (("front",(.14,-1,.018)),("side",(1,-.17,.08))):
        frame = capture(source,direction,HERE/("full-"+angle+".png"))
        capture(target,direction,HERE/("near-"+angle+".png"),frame)


if __name__=="__main__":
    if sys.argv[-2:] == ["--","save"]:
        folder = HERE/"alternatives"
        folder.mkdir(exist_ok=True)
        if any(folder.glob("stepsire-near.*")):
            raise FileExistsError("Keep previous alternative intact")
        trial(folder,save=True)
    else:
        with tempfile.TemporaryDirectory() as folder:
            trial(Path(folder))
