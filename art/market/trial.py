"""Run market authoring and reimport checks in an isolated temporary folder."""
from pathlib import Path
import sys
import tempfile
import traceback

import bpy

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0,str(HERE))
import build


def trial(stem, folder):
    group, = [name for name, stems in build.GROUPS.items() if stem in stems]
    module = build.importlib.import_module(group)
    source, = (HERE.parents[1]/"assets").rglob(stem+".glb")
    target = folder/source.name
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(source))
    getattr(module,stem)()
    bpy.context.view_layer.update()
    bpy.ops.export_scene.gltf(filepath=str(target),export_format="GLB")
    assert target.read_bytes()!=source.read_bytes(), "identical GLB"
    src,dst = build.glb(source),build.glb(target)
    errors = list(build.issues(src,dst))
    if errors:
        raise ValueError(errors)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(target))
    module.verify(stem)
    return build.stats(dst)


if __name__=="__main__":
    failures = []
    with tempfile.TemporaryDirectory() as folder:
        for stem in sys.argv[sys.argv.index("--")+1:]:
            try:
                result = trial(stem, Path(folder))
                message = f"Trial passed {result}. Temporary export only. See coverage.md for staged files."
            except Exception as exc:
                traceback.print_exc()
                message = f"Trial failed {type(exc).__name__} {exc}"
                failures.append(stem)
            print("TRIAL",stem,message)
            build.checkpoint(stem,message)
    if failures:
        raise ValueError(failures)
