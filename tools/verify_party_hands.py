"""Compare old and new *referenced* geometry, textures and animation curves: run with original/new character folders."""
import sys
from pathlib import Path
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from rebuild_party_hands import read,acc,basis
def islands(t):
 if not t.size:return 0
 _,ti=np.unique(t,return_inverse=True);ti=ti.reshape(t.shape)
 return connected_components(coo_matrix((np.ones(ti.size),(ti.ravel(),ti[:,[1,2,0]].ravel())),shape=(ti.max()+1,)*2),directed=False,return_labels=False)
def data(path):
 g,b=read(path);pr=g['meshes'][0]['primitives'][0];a={k:acc(g,b,i) for k,i in pr['attributes'].items()};t=acc(g,b,pr['indices']).reshape(-1,3);return g,b,a,t
def assert_eq(a,b):
 assert a==b
def mb(g,b,i):
 v=g['bufferViews'][i];o=v.get('byteOffset',0);return b[o:o+v['byteLength']]
for role in ['khim','aom','ek']:
 src,dst=[Path(p)/('party_'+role+'.glb') for p in sys.argv[1:]]
 g,b,a,t=data(src);h,r,c,f=data(dst)
 for key in ['materials','nodes','skins','animations','textures','samplers']:assert_eq(g.get(key),h.get(key))
 for k in g['images']:assert_eq(mb(g,b,k['bufferView']),mb(h,r,h['images'][g['images'].index(k)]['bufferView']))
 for anim in g['animations']:
  for sample in anim['samplers']:
   for field in ('input','output'):assert np.array_equal(acc(g,b,sample[field]),acc(h,r,sample[field]))
 for skin in g['skins']:assert np.array_equal(acc(g,b,skin['inverseBindMatrices']),acc(h,r,skin['inverseBindMatrices']))
 def joints(a):return a['JOINTS_0'][np.arange(len(a['POSITION'])),a['WEIGHTS_0'].argmax(1)]
 jo,jn=joints(a),joints(c);old=np.isin(jo,[8,15]);new=np.isin(jn,[8,15]);non=np.flatnonzero(~old)
 for k in a:assert np.array_equal(a[k][~old],c[k][~new])
 back=np.full(len(jo),-1);back[non]=np.arange(len(non));assert np.array_equal(back[t[~old[t[:,0]]]],f[~new[f[:,0]]])
 assert np.all(c['COLOR_0'][~new]==255)
 for s,j in [(-1,8),(1,15)]:
  srcp=a['POSITION'][jo==j];yp=srcp[:,1].max();rim=srcp[srcp[:,1]>yp-.004];anchor=(rim.min(0)+rim.max(0))*.5;idtip=srcp[srcp[:,1]<yp-.11];tip=(idtip.min(0)+idtip.max(0))*.5
  th=np.degrees(np.arctan2(anchor[2]-tip[2],anchor[1]-tip[1]));m=basis(th,s);local=(c['POSITION']-anchor)@m
  ft=f[jn[f[:,0]]==j];assert np.all(jn[ft]==j);assert len(ft)>1700
  assert islands(ft)==1
  edges=np.sort(ft[:,[0,1,1,2,2,0]].reshape(-1,2),axis=1);_,n=np.unique(edges,axis=0,return_counts=True);assert np.all(n==2)
  fit={'khim':(1.,1.04),'aom':(.93,.95),'ek':(1.12,1.075)}[role]
  fingers=ft[(local[ft,1]>.102*fit[1]).all(1)];thumb=ft[(local[ft,0]>.042*fit[0]).all(1)]
  assert islands(fingers)==4 and len(thumb)>20 and islands(thumb)==1,(role,s,islands(fingers),len(thumb))
  assert np.any(local[ft,1]<-.008) and np.any(local[ft,1]>.135) # cuff overlaps forearm
 print(role,'2 single watertight hands; each 4 separate distal digits + lateral thumb; original 19 joints,',len(g['animations']),'clips, atlas, nonhand vertices and triangle IDs unchanged; byte delta',dst.stat().st_size-src.stat().st_size)
