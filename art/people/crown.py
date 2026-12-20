"""Close one inspected head ring while retaining original skin attributes."""
import numpy as np


def close(model):
    prim = model.d["meshes"][0]["primitives"][0]
    attr = prim["attributes"]
    points = model.read(attr["POSITION"])
    rim = np.flatnonzero(points[:,1]>points[:,1].max()-.0001)
    assert len(rim)==49 and np.linalg.norm(points[rim[0]]-points[rim[-1]])<.0001
    for field in ("JOINTS_0","WEIGHTS_0"):
        weights = model.read(attr[field])[rim]
        assert np.allclose(weights,weights[0])
    idx = model.read(prim["indices"]).ravel()
    edges = [tuple(sorted((int(i),int(j)))) for i,j,k in idx.reshape(-1,3) for i,j in ((i,j),(j,k),(k,i))]
    assert all(edges.count(tuple(sorted((i,j))))==1 for i,j in zip(rim,rim[1:]))
    centre = len(points)
    for key,slot in list(attr.items()):
        v = model.read(slot)
        new = v[rim[0]].copy()
        if key=="POSITION":
            new = v[rim[:-1]].mean(0)
            new[1]+=.001
            new_centre = new
        if key=="NORMAL":
            new[:] = (0,1,0)
        if key=="TEXCOORD_0":
            new = v[rim[:-1]].mean(0)
        attr[key] = model.add(np.vstack((v,new)),model.d["accessors"][slot]["componentType"])
    faces = [(centre,j,i) for i,j in zip(rim,rim[1:])]
    assert all(np.cross(points[j]-new_centre,points[i]-new_centre)[1]>0 for _,j,i in faces)
    prim["indices"] = model.add(np.append(idx,np.ravel(faces)),5123)
