"""Compare moving versus fixed recorder mesh overlaps across the gauge travel."""
from pathlib import Path
import json
import sys
from math import radians
import bpy
from mathutils import Matrix
from mathutils.bvhtree import BVHTree

HERE = Path(__file__).resolve().parent


def shape(o):
    m = o.data
    m.calc_loop_triangles()
    return BVHTree.FromPolygons([o.matrix_world@v.co for v in m.vertices],
                                [tuple(t.vertices) for t in m.loop_triangles],all_triangles=True)


def scan(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(path))
    scene = bpy.context.scene
    pivots = [scene.objects[n] for n in ("MeterNeedle","Reel_L","Reel_R")]
    rest = [o.matrix_local.copy() for o in pivots]
    assert all(m.to_3x3().is_identity for m in rest)
    groups = [[o for o in p.children_recursive if o.type=="MESH"] for p in pivots]
    fixed = {o.name:shape(o) for o in scene.objects if o.type=="MESH" and not any(o in g for g in groups)}
    collisions = {}
    for tick in range(85):
        for i,p in enumerate(pivots):
            angle = min(tick,44) if not i else tick
            p.matrix_local = rest[i]@Matrix.Rotation(-radians(angle),4,"Y")
        bpy.context.view_layer.update()
        previous = dict(fixed)
        for group in groups:
            moving = {o.name:shape(o) for o in group}
            for name,a in moving.items():
                for other,b in previous.items():
                    if a.overlap(b):
                        collisions.setdefault(name+" / "+other,[]).append(tick)
            previous.update(moving)
    return collisions


def compare(path):
    a = scan(HERE.parents[1]/"assets/models/weapons/reel_recorder.glb")
    b = scan(path)
    new = {k:sorted(set(t)-set(a.get(k,[]))) for k,t in b.items() if set(t)-set(a.get(k,[]))}
    print("GAUGE",len(a),len(b),[(k,len(t)) for k,t in new.items()])
    return dict(original=a,candidate=b,additional=new)


if __name__=="__main__":
    refit = "refit" in sys.argv
    report = compare(HERE/("alternatives" if refit else "exports")/"reel_recorder.glb")
    (HERE/("gauge-fit.json" if refit else "gauge.json")).write_text(json.dumps(report)+"\n")
    if refit:
        assert not report["additional"]
