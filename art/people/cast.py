"""Apply the verified crown repair on isolated copies and render a high view."""
from pathlib import Path
import sys
import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0,str(HERE))
sys.path.insert(0,str(HERE.parent))
from build import Model, CAST, load
from crown import close
from check_models import glb, issues, stats
from compare import render_scene

folder = HERE/"alternatives"
folder.mkdir(exist_ok=True)
for source in CAST:
    staged = HERE/"exports"/source.name
    target = folder/("mali-pocket.glb" if source.stem=="mali" else source.name)
    master = target.with_suffix(".blend")
    if not target.exists() and not master.exists():
        assert source.stem!="mali"
        model = Model(staged)
        model.d["materials"].pop()  # Model reserves a new clothing slot.
        close(model)
        model.save(target)
        load(target)
        bpy.ops.wm.save_as_mainfile(filepath=str(master))
    assert master.exists()
    a,b = glb(staged),glb(target)
    assert not list(issues(a,b))
    assert stats(b)[0]-stats(a)[0]==48
    assert all(a[k]==b[k] for k in ("skins","nodes","animations","images"))
    objects = load(target)
    body = next(o for o in objects if o.name.endswith("character skin"))
    top = max((body.matrix_world@v.co for v in body.data.vertices),key=lambda p:p.z)
    print("CROWN",source.stem,stats(b),flush=True)
    render_scene((-.12,1,.86),folder/(source.stem+".png"),(top-Vector((0,0,.08)),.35))
