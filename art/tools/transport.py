"""Only persist a new transport variant after the exported motion test passes."""
from pathlib import Path
import sys
from tempfile import TemporaryDirectory
import shutil
import bpy

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0,str(HERE))
sys.path.insert(0,str(HERE.parent))
from build import load,recorder,SOURCES
from gauge import compare
from compare import capture
from check_models import glb,issues

out = HERE/"alternatives"
out.mkdir(exist_ok=True)
if any(out.glob("reel_recorder.*")):
    raise FileExistsError("Use gauge.py -- refit to retest")
with TemporaryDirectory() as folder:
    path = Path(folder)/"reel_recorder.glb"
    source = SOURCES[path.stem]
    before = load(source)
    recorder(clearance=True)
    bpy.context.view_layer.update()
    bpy.ops.wm.save_as_mainfile(filepath=str(path.with_suffix(".blend")))
    bpy.ops.export_scene.gltf(filepath=str(path),export_format="GLB",export_extras=True)
    after = load(path)
    for node,(matrix,parent) in before.items():
        new,owner = after[node]
        assert owner==parent and max(abs(x) for row in matrix-new for x in row)<1e-5,node
    assert not list(issues(glb(source),glb(path)))
    assert not compare(path)["additional"]
    capture(path,(.12,-1,.22),out/"transport.png")
    for item in (path,path.with_suffix(".blend")):
        shutil.copyfile(item,out/item.name)
