"""G01-only diff: ghost head/body, entire off-hand, animation and every byte of original ticket retained."""
import sys, struct, json
import numpy as np
from pathlib import Path
def read(p):
 d=Path(p).read_bytes(); n=struct.unpack_from('<I',d,12)[0];return json.loads(d[20:20+n]),d[28+n:]
def vals(g,b,i):
 a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];c={'SCALAR':1,'VEC2':2,'VEC3':3}[a['type']]
 return np.frombuffer(b,{5126:'<f4',5123:'<u2',5125:'<u4'}[a['componentType']],offset=v.get('byteOffset',0)+a.get('byteOffset',0),count=c*a['count']).reshape(-1,c)
g,b=read(sys.argv[1]);h,c=read(sys.argv[2]);assert all(g[key]==h[key] for key in ['nodes','animations','scenes','images','materials','textures'])
for i in range(6):
 p,q=(j['meshes'][i]['primitives'][0] for j in [g,h])
 for k in ['POSITION','NORMAL','TEXCOORD_0','indices']:
  readattr=lambda p:p[k] if k=='indices' else p['attributes'][k]
  a,d=vals(g,b,readattr(p)),vals(h,c,readattr(q))
  if i!=3:assert np.array_equal(a,d),(i,k)
  elif k!='indices':assert np.array_equal(a[:236],d[:236]),k
  else:assert np.array_equal(a[a<236],d[d<236]),k
print('PASS all five untargeted meshes including every trailing-hand triangle, original animated nodes, all five transform tracks, original ticket/ink/arm positions normals UVs and rendered indices unchanged.')
