"""Fit Mali on a separate copy and close the open crown in the original skin."""
from pathlib import Path
import sys
import bpy
import numpy as np

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0,str(HERE))
from build import Model, dress, SOURCES, load

folder = HERE/"alternatives"
folder.mkdir(exist_ok=True)
target = folder/"mali-pocket.glb"
if target.exists() or target.with_suffix(".blend").exists():
    raise FileExistsError(target)
source = SOURCES/"models/characters/mali.glb"
model = Model(source)
# The original pocket was at waist height. Remove its projecting pencil from
# the fitting surface, then seat it under the raised pocket lip.
body = model.d["meshes"][0]["primitives"][0]
indices = model.read(body["indices"]).reshape(-1,3)
pencil = np.unique(indices[5260:5274])
assert not np.intersect1d(pencil,np.delete(indices,np.s_[5260:5274],axis=0)).size
base = body["attributes"]
verts = model.read(base["POSITION"])
rod = verts[pencil].copy()
assert np.allclose(np.ptp(rod,axis=0),(.013,.042,.011),atol=.005)
verts[pencil,2] += .060
base["POSITION"] = model.add(verts)
dress(model,"mali",refit=True)
prim = model.d["meshes"][0]["primitives"][0]
attr = prim["attributes"]
points = model.read(attr["POSITION"])
lip = model.nodes["d_pocket"]["primitives"][0]["attributes"]
points[pencil] = rod-rod.mean(0)+(.020,1.150,-.201)
attr["POSITION"] = model.add(points)
for key in ("JOINTS_0","WEIGHTS_0"):
    weights = model.read(attr[key])
    weights[pencil] = model.read(lip[key])[-4]
    attr[key] = model.add(weights,model.d["accessors"][attr[key]]["componentType"])
from crown import close
close(model)
model.save(target)
original = Model(source)
assert all(model.d[k]==original.d[k] for k in ("nodes","skins","animations","images"))
load(target)
bpy.ops.wm.save_as_mainfile(filepath=str(target.with_suffix(".blend")))
print("REFIT",target)
