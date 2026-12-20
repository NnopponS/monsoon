"""Close only measured distal loops, preserving the original finger bases."""
from pathlib import Path
import sys
import numpy as np
import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0,str(HERE))
sys.path.insert(0,str(HERE.parent))
from build import Model, load
from wrists import loops
from check_models import glb, issues, stats
from compare import render_scene


def repair_thumb(model):
    # Villager B has three stretched seam pairs on the thumb. Infer the missing
    # radial sample from the six intact positions of each seven-sided slice.
    attr = model.d["meshes"][0]["primitives"][0]["attributes"]
    points = model.read(attr["POSITION"])
    normals = model.read(attr["NORMAL"])
    angle = np.arange(7)*2*np.pi/7
    basis = np.column_stack((np.ones(7),np.cos(angle),np.sin(angle)))
    for start in (3237,3245,3253):
        assert np.allclose(points[start],points[start+7])
        data = points[start+1:start+7]
        fit = np.linalg.lstsq(basis[1:],data,rcond=None)[0]
        assert np.max(np.linalg.norm(basis[1:]@fit-data,axis=1))<.001
        fixed = basis[0]@fit
        delta = fixed-points[start]
        print("THUMB",start,delta*1000)
        assert .009<delta[0]<.016 and np.linalg.norm(delta[1:])<.002
        points[[start,start+7]] = fixed
        n = normals[start+1]+normals[start+6]
        normals[[start,start+7]] = n/np.linalg.norm(n)
    attr["POSITION"] = model.add(points)
    attr["NORMAL"] = model.add(normals)


def finish(model):
    prim = model.d["meshes"][0]["primitives"][0]
    attr = prim["attributes"]
    arrays = {k:model.read(v) for k,v in attr.items()}
    points = arrays["POSITION"]
    indices = model.read(prim["indices"]).reshape(-1,3)
    additional = []
    stems = []
    for ring,pts,graph,ids in loops(model):
        assert len(ring)==7 and all(len(graph[i])==2 for i in ring)
        diameter = np.linalg.norm(pts[:,None,:]-pts[None,:,:],axis=2).max()
        if diameter>.012:
            continue
        rim = [(j,i) for a,b,c in indices for i,j in ((a,b),(b,c),(c,a))
               if ids[i] in ring and ids[j] in graph[ids[i]]]
        assert len(rim)==7
        centre = pts.mean(0)
        normal = sum(np.cross(points[i]-centre,points[j]-centre) for i,j in rim)
        normal /= np.linalg.norm(normal)
        centre += normal*diameter*.26
        tip = len(arrays["POSITION"])
        stems.append(centre)
        picks = [i for i,j in rim]
        for key,array in arrays.items():
            new = array[picks].mean(0)
            if key in ("JOINTS_0","WEIGHTS_0"):
                assert np.allclose(array[picks],array[picks[0]])
                new = array[picks[0]]
            elif key=="POSITION":
                new = centre
            elif key=="NORMAL":
                new = normal
            arrays[key] = np.vstack((array,new))
        additional.extend((i,j,tip) for i,j in rim)
    assert len(stems)==10
    for key,array in arrays.items():
        attr[key] = model.add(array,model.d["accessors"][attr[key]]["componentType"])
    prim["indices"] = model.add(np.vstack((indices,additional)).ravel(),5123)


for stem in sys.argv[sys.argv.index("--")+1:]:
    assert stem in ("player","villager_a","villager_b","villager_c")
    folder = HERE/"alternatives"
    src = folder/(stem+".glb")
    dst = folder/(stem+"-hands.glb")
    master = dst.with_suffix(".blend")
    if not dst.exists() and not master.exists():
        model = Model(src)
        model.d["materials"].pop()
        if stem=="villager_b":
            repair_thumb(model)
        finish(model)
        model.save(dst)
        load(dst)
        bpy.ops.wm.save_as_mainfile(filepath=str(master))
    assert master.exists()
    a,b = glb(src),glb(dst)
    assert stats(b)[0]-stats(a)[0]==70 and not list(issues(a,b))
    assert all(a[k]==b[k] for k in ("nodes","skins","animations","images"))
    remaining = list(loops(Model(dst)))
    assert len(remaining)==10
    print("TIPS",stem,stats(b),len(remaining),flush=True)
    if stem in ("player","villager_b"):
        for path,label in ((src,"before"),(dst,"after")):
            load(path)
            if stem=="villager_b":
                render_scene((-.71,.44,-.78),folder/("thumb-"+label+".png"),(Vector((.226,.068,.948)),.175))
                continue
            render_scene((-.38,.59,-1),folder/("fingers-"+label+".png"),(Vector((-.249,.043,.853)),.20))
