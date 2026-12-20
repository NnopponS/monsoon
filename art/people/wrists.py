"""Measure positional boundary components influenced by the wrist joints."""
from pathlib import Path
from collections import Counter, defaultdict
import sys
import numpy as np

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0,str(HERE))
from build import Model, CAST

def loops(m):
    prim = m.d["meshes"][0]["primitives"][0]
    attr = prim["attributes"]
    coords,ids = np.unique(m.read(attr["POSITION"]).round(5),axis=0,return_inverse=True)
    faces = ids.ravel()[m.read(prim["indices"]).reshape(-1,3)]
    edges = Counter(tuple(sorted((i,j))) for a,b,c in faces for i,j in ((a,b),(b,c),(c,a)))
    graph = defaultdict(set)
    for (a,b),count in edges.items():
        if count==1:
            graph[a].add(b)
            graph[b].add(a)
    names = [m.d["nodes"][i]["name"] for i in m.d["skins"][0]["joints"]]
    joints = m.read(attr["JOINTS_0"])[:,0]
    wrist = set(ids.ravel()[np.isin(joints,[names.index("wrist_L"),names.index("wrist_R")])])
    remaining = set(graph)
    while remaining:
        pending = [remaining.pop()]
        seen = set(pending)
        while pending:
            new = graph[pending.pop()] & remaining
            seen.update(new)
            remaining.difference_update(new)
            pending.extend(new)
        if not seen & wrist:
            continue
        yield seen,coords[list(seen)],graph,ids.ravel()


if __name__=="__main__":
    for src in CAST:
        for seen,pts,graph,_ in loops(Model(HERE/"exports"/src.name)):
            print("LOOP",src.stem,len(seen),set(len(graph[i]) for i in seen),
                  (pts.mean(0)*1000).round(1), (np.ptp(pts,axis=0)*1000).round(1))
