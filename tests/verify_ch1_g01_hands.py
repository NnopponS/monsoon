"""Compare original and revised G01 assets structurally, independent of the importer."""
import sys,json,struct,hashlib
from pathlib import Path
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
def load(p):
 b=Path(p).read_bytes();j=struct.unpack_from('<I',b,12)[0];return json.loads(b[20:20+j]),b[28+j:]
def unpack(j,b,idx):
 a=j['accessors'][idx];v=j['bufferViews'][a['bufferView']];n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
 return np.frombuffer(b,dtype={5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']],offset=v.get('byteOffset',0)+a.get('byteOffset',0),count=n*a['count']).reshape(-1,n)
x,b0=load(sys.argv[1]);y,b1=load(sys.argv[2])
# All source buffers remain available exactly; this includes timings, all five
# animation output streams, face/eyes and all raster bytes. No new textures.
assert b1[:len(b0)]==b0 and all(x[k]==y[k] for k in ['nodes','animations','scenes','images','materials','textures'])
assert [x['meshes'][i] for i in [1,2,4,5]]==[y['meshes'][i] for i in [1,2,4,5]]
for i in [0,3]:
 pr=y['meshes'][i]['primitives'][0];pts=unpack(y,b1,pr['attributes']['POSITION']);nn=unpack(y,b1,pr['attributes']['NORMAL'])
 assert np.isfinite(pts).all() and np.max(abs(np.linalg.norm(nn,axis=1)-1))<.003
 tri=unpack(y,b1,pr['indices']).reshape(-1,3);u,inv=np.unique(pts.round(5),axis=0,return_inverse=True);a,b,c=inv[tri].T
 _,l=connected_components(coo_matrix((np.ones(3*len(a)),(np.r_[a,b,c],np.r_[b,c,a])),shape=(len(u),len(u))),directed=False);lab=l[inv]
 counts=np.bincount(lab);new=np.argmax(counts);assert counts[new]>1000
 keep=lab==new;faces=tri[keep[tri].all(1)];assert len(faces)>=2000
 ed=np.sort(np.vstack([faces[:,[0,1]],faces[:,[1,2]],faces[:,[2,0]]]),axis=1);_,mult=np.unique(ed,axis=0,return_counts=True);assert (mult==2).all(),'new hand has nonmanifold edges'
 assert np.min(np.ptp(pts[keep],axis=0))>.045
 before=x['meshes'][i]['primitives'][0];oldp=unpack(x,b0,before['attributes']['POSITION']);oldu=unpack(x,b0,before['attributes']['TEXCOORD_0']);uv=unpack(y,b1,pr['attributes']['TEXCOORD_0'])
 if i==3:
  ticket=oldu[:,0]>.85
  original={tuple(w) for w in np.c_[oldp[ticket],oldu[ticket]]};after={tuple(w) for w in np.c_[pts[~keep],uv[~keep]]}
  assert original.issubset(after),'paper and its ink lost'
 print(y['meshes'][i]['name'],int(keep.sum()),'welded hand vertices and',len(faces),'triangles, 2 faces per edge, retained',int((~keep).sum()),'original arm/costume/prop vertices')
print('PASS original binary prefix, six mesh owners, five Presence channels, materials, 4 untouched meshes and ticket surface geometry/UV')
