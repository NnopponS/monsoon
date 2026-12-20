"""Reopen every staged master and export. No saves, scripts or runtime imports."""
from pathlib import Path
import math
import sys
import bpy

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0,str(HERE))
from check_models import glb, stats, FAMILIES


def inspect(path):
    if path.suffix == ".blend":
        bpy.ops.wm.open_mainfile(filepath=str(path),load_ui=False,use_scripts=False)
    else:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=str(path))
    objects = [o for o in bpy.context.scene.objects if o.type=="MESH" and o.data.polygons]
    if not objects:
        raise ValueError("Empty scene")
    for o in objects:
        if not all(math.isfinite(x) for row in o.matrix_world for x in row):
            raise ValueError("Invalid transform "+o.name)
        if not all(math.isfinite(x) for v in o.data.vertices for x in v.co):
            raise ValueError("Invalid vertex "+o.name)
    return len(objects)


rows = []
errors = []
families = (*FAMILIES,"hardware","chamber","kit","outskirts")
sets = [(name,HERE/name/"masters",HERE/name/"exports") for name in families]
extras = sorted(HERE.glob("*/alternatives"))
sets.extend((folder.parent.name+" option",folder,folder) for folder in extras)
for family,work,out in sets:
    masters = {p.stem:p for p in work.glob("*.blend")}
    exports = {p.stem:p for p in out.glob("*.glb")}
    if not masters or masters.keys()!=exports.keys():
        raise ValueError((family,masters.keys()^exports.keys()))
    for stem in sorted(masters):
        try:
            a = inspect(masters[stem])
            b = inspect(exports[stem])
            tris,prim = stats(glb(exports[stem]))
            rows.append(f"| {family} | {stem} | {a} | {b} | {tris} | {prim} |")
        except Exception as exc:
            errors.append((family,stem,str(exc)))
    print("REOPENED",family,len(rows),flush=True)
if errors:
    raise ValueError(errors)
options = sum(1 for folder in extras for p in folder.glob("*.glb"))
(HERE/"stage.md").write_text(f"""# Blender staging inventory

Blender opened {len(rows)-options} main pairs and {options} alternatives. Scene meshes with faces, finite local vertices and finite transforms checked. Counts can differ after export. This test does not certify appearance, motion, performance or gameplay.

| Family | Stem | Master meshes | Import meshes | GLB triangles | GLB primitives |
|---|---|---:|---:|---:|---:|
"""+"\n".join(rows)+"\n", encoding="utf8")
