"""Check owner plate seating in recorder parent coordinates, before common tilt."""
from pathlib import Path
import sys
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0,str(HERE))
from room_audit import bpy, load


def surfaces(path, transform):
    load(path)
    result = {}
    for ob in bpy.context.scene.objects:
        if ob.type != "MESH":
            continue
        points = [transform @ ob.matrix_world @ v.co for v in ob.data.vertices]
        result[ob.name] = BVHTree.FromPolygons(points,[p.vertices[:] for p in ob.data.polygons])
        if path.stem=="owner_mark":
            print("MARK",ob.name,[(round(min(a)*1000,3),round(max(a)*1000,3)) for a in zip(*points)])
    return result


def ray(trees,x,y,z,sign):
    hits = [(round(p.z*1000,4),name) for name,t in trees.items()
            if (p:=t.ray_cast((x/1000,y/1000,z/1000),(0,0,sign))[0]) is not None]
    return (min if sign>0 else max)(hits,default=(None,None))


if __name__=="__main__":
    assets = HERE.parents[1]/"assets"
    for variant in ("source","exports","alternatives"):
        recorder = assets/"models/weapons" if variant=="source" else HERE/variant
        mark = assets/"ch1_p00" if variant=="source" else HERE/"exports"
        case = surfaces(recorder/"reel_recorder.glb", Matrix.Translation((0,0,.049)) @ Matrix.Rotation(-1.570796,4,"X"))
        plate = surfaces(mark/"owner_mark.glb",Matrix.Translation((.09,.079,.11)))
        for x,y in [(54,70),(126,70),(54,88),(126,88),(90,79),(60,79),(120,79)]:
            print("SEAT",variant,x,y,ray(plate,x,y,90,1),ray(case,x,y,200,-1))
        samples = []
        for x in range(54,127):
            for y in range(70,89):
                bottom,_ = ray(plate,x,y,90,1)
                if bottom is None:
                    continue
                top,name = ray(case,x,y,200,-1)
                assert top is not None
                samples.append((x,y,bottom-top))
        supported = [(x,y) for x,y,g in samples if abs(g)<.001]
        print("BASE",variant,len(supported),len(samples),min(g for x,y,g in samples),max(g for x,y,g in samples))
        assert all((x,y) in supported for x in (60,90,120) for y in (78,79,80))
        assert all(g>=-.001 for x,y,g in samples)
