"""Check the reimported shelf assembly, including plank gaps and candle clearance."""
from pathlib import Path
import json
import math
import sys
sys.dont_write_bytecode = True
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from compare import render_scene
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

HERE = Path(__file__).resolve().parent


def surface(o):
    return BVHTree.FromPolygons([o.matrix_world@v.co for v in o.data.vertices],
                                [tuple(p.vertices) for p in o.data.polygons])


def measure():
    objects = bpy.context.scene.objects
    shelf = surface(objects["Split planks and knees"])
    wax = [surface(o) for o in objects if o.name.startswith(("Spent votives","Flame"))]
    bundles = {o.parent.name:o for o in objects if o.name.startswith("Knotted cloth")}
    assert len(bundles)==26 and len(wax)==10
    trees = {name:surface(o) for name,o in bundles.items()}
    rows = {}
    for name,obj in sorted(bundles.items()):
        points = [obj.matrix_world@v.co for v in obj.data.vertices]
        base = min(p.z for p in points)
        corners = {tuple(round(x,6) for x in p) for p in points if p.z<base+.00001}
        assert len(corners)==8
        gaps = []
        centre = sum((Vector(c) for c in corners),Vector())/len(corners)
        angles = []
        for corner in corners:
            point = Vector(corner)
            hit,normal,_,_ = shelf.ray_cast(point+Vector((0,0,.02)),Vector((0,0,-1)),.04)
            if hit and normal.z>.9:
                angles.append(math.atan2(point.y-centre.y,point.x-centre.x))
                gaps.append(round((point.z-hit.z)*1000,3))
        angles.sort()
        assert len(angles)>=3
        widest = max(b-a for a,b in zip(angles,angles[1:]+[angles[0]+math.tau]))
        rows[name] = dict(supported=len(gaps),gap_mm=gaps,base_centre_inside=widest<math.pi,
                          largest_arc_deg=round(math.degrees(widest),2),
                          wax_vertex_gap_mm=round(1000*min(t.find_nearest(p)[3] for p in points for t in wax),2),
                          wax_hits=sum(len(t.overlap(trees[name])) for t in wax),
                          neighbours=[k for k,t in trees.items() if k!=name and t.overlap(trees[name])],
                          shelf_hits=len(shelf.overlap(trees[name])))
    return rows


if __name__=="__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(HERE/"exports/chamber.glb"))
    rows = measure()
    (HERE/"supports.json").write_text(json.dumps(rows,indent=2)+"\n")
    for name,row in rows.items():
        if row["supported"]<8 or row["wax_hits"] or row["neighbours"]:
            print("OUTLIER",name,row)
    print("CENTRES",max(r["largest_arc_deg"] for r in rows.values()))
    assert all(r["base_centre_inside"] and not r["wax_hits"] and not r["neighbours"] for r in rows.values())
    if "render" in sys.argv:
        for obj in list(bpy.context.scene.objects):
            if obj.type=="MESH" and not obj.name.startswith(("Knotted cloth","Split planks","Clips and","Spent votives","Flame")):
                obj.hide_render=True
        render_scene((.01,-1,.12),HERE/"shelf-front.png",(Vector((0,2.15,1.4)),6.45))
        render_scene((.82,-1,.23),HERE/"shelf-detail.png",(Vector((.25,2.15,.85)),1.65))
    print("NEAREST",min((r["wax_vertex_gap_mm"],n) for n,r in rows.items()))
