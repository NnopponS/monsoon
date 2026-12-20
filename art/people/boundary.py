"""Audit top boundary rings and wrist openings without editing the evaluated mesh."""
from pathlib import Path
import sys
import json
from collections import Counter
import numpy as np

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0,str(HERE))
from build import Model, CAST


def report(path):
    m = Model(path)
    prim = m.d["meshes"][0]["primitives"][0]
    a = prim["attributes"]
    points = m.read(a["POSITION"])
    _,index = np.unique(points.round(5),axis=0,return_inverse=True)
    index = index.ravel()
    faces = m.read(prim["indices"]).reshape(-1,3)
    edge_count = Counter(tuple(sorted((index[a],index[b]))) for i,j,k in faces
                         for a,b in ((i,j),(j,k),(k,i)))
    edges = [e for e,n in edge_count.items() if n==1]
    nodes = [m.d["nodes"][i]["name"] for i in m.d["skins"][0]["joints"]]
    joints = m.read(a["JOINTS_0"])[:,0]
    high = points[:,1].max() - (.001 if path.parent.name=="alternatives" else 0)
    top = np.flatnonzero(points[:,1]>high-.0001)
    ring = set(index[top])
    result = {"rim_points":len(ring),"open_rim_edges":sum(i in ring and j in ring for i,j in edges)}
    for side in "LR":
        wrist = set(index[joints==nodes.index("wrist_"+side)])
        result[side+"_wrist_boundary_edges"] = sum(i in wrist and j in wrist for i,j in edges)
    return result


summary = {}
for source in CAST:
    staged = HERE/"exports"/source.name
    summary[source.stem] = {"original":report(source),"staged":report(staged)}
    if source.stem=="mali":
        target = HERE/"alternatives/mali-pocket.glb"
    else:
        target = HERE/"alternatives"/source.name
    if target.exists():
        result = report(target)
        assert result["open_rim_edges"]==0 and result["rim_points"]==49
        summary[source.stem]["refit"] = result
    print("BOUNDARY",source.stem,summary[source.stem].get("refit"))
summary["mali"]["refit"] = report(HERE/"alternatives/mali-pocket.glb")
print("BOUNDARY refit",summary["mali"]["refit"])
(HERE/"boundary.json").write_text(json.dumps(summary,indent=2)+"\n")
