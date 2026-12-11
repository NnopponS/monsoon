"""Adapt the connected MONSOON sculpt to the existing Khim / Aom / Ek rigs.
Run: python tools/rebuild_party_hands.py BASE_PROJECT/assets/models/characters PROJECT/assets/models/characters
Other geometry, atlas, skin, joints and original animation data are left untouched.
"""
import json,struct,sys
from pathlib import Path
import numpy as np
from party_hand_surface import hand

TYPES={5126:'<f4',5123:'<u2',5121:'u1',5125:'<u4'}
WIDTH={'VEC2':2,'VEC3':3,'VEC4':4,'SCALAR':1,'MAT4':16}
# Width, palm/finger length and thickness by role; flex deliberately differs.
FITS={'khim':(.99,1.04,1.01,.99),'aom':(.93,.95,.91,.83),'ek':(1.12,1.075,1.20,1.15)}
def basis(angle,side):
 t=np.deg2rad(angle)
 return np.array([[0,0,float(side)],[np.sin(t),-np.cos(t),0],[-np.cos(t),-np.sin(t),0]])
def read(p):
 d=p.read_bytes();n=struct.unpack_from('<I',d,12)[0];return json.loads(d[20:20+n]),bytearray(d[28+n:])
def acc(g,b,i):
 a=g['accessors'][i];v=g['bufferViews'][a['bufferView']]
 return np.frombuffer(b,TYPES[a['componentType']],count=a['count']*WIDTH[a['type']],offset=v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,WIDTH[a['type']]).copy()
def put(g,b,a,kind,ct,target,bounds=False):
 a=np.ascontiguousarray(a,dtype=TYPES[ct]);b.extend(bytes(-len(b)%4));off=len(b);b.extend(a.tobytes());g['bufferViews'].append({'buffer':0,'byteOffset':off,'byteLength':a.nbytes,'target':target})
 ac={'bufferView':len(g['bufferViews'])-1,'componentType':ct,'type':kind,'count':len(a)}
 if bounds:ac.update(min=a.min(0).tolist(),max=a.max(0).tolist())
 g['accessors'].append(ac);return len(g['accessors'])-1
def adapt(role,src,out,sculpts):
 g,b=read(src);q=g['meshes'][0]['primitives'][0];at=q['attributes'];A={k:acc(g,b,i) for k,i in at.items()};idx=acc(g,b,q['indices']).reshape(-1,3)
 p=A['POSITION'];j=A['JOINTS_0'];w=A['WEIGHTS_0'];jdom=j[np.arange(len(p)),w.argmax(1)]
 wrists=[g['skins'][0]['joints'].index(next(i for i,n in enumerate(g['nodes']) if n['name']==s)) for s in ('wrist_L','wrist_R')]
 old=np.isin(jdom,wrists)
 assert old.sum()==470 and (old[idx].all(1)==old[idx].any(1)).all(),"refusing to stack revisions or remove triangles shared with forearm"
 body=np.nonzero(~old)[0];remap=np.zeros(len(p),np.int64);remap[body]=np.arange(len(body))
 body_faces=remap[idx[~old[idx[:,0]]]];comp={k:[v[body]] for k,v in A.items()};faces=[body_faces]
 tint=[np.full((len(body),3),255,'u1')]
 for side,joint in zip([-1,1],wrists):
  ov=p[jdom==joint];y_max=ov[:,1].max();rim=ov[ov[:,1]>y_max-.004]
  anchor=(rim.min(0)+rim.max(0))*.5
  oldpts=ov[ov[:,1]<y_max-.11]; tip=(oldpts.min(0)+oldpts.max(0))*.5
  angle=np.rad2deg(np.arctan2(anchor[2]-tip[2],anchor[1]-tip[1]))
  m=basis(angle,side);orig=basis(22 if side<0 else 31,side)
  orig_anchor=np.array([-.2359731,.8940676,-.08251166]) if side<0 else np.array([.24967508,.8940409,-.13892424])
  v,n,f,c=sculpts[side];u=(v-orig_anchor)@orig;n=n@orig
  # Fit each wrist from actual rest geometry rather than offsetting by actor origin.
  fit=np.array(FITS[role][:3]);depth=FITS[role][3]
  # Support through the forearm cuff; leave a few millimetres of overlap so no daylight
  # appears during turns. Old 6 disconnected components are not retained beneath.
  loc=u*fit;curl=np.clip((u[:,1]-.073)/.077,0,1)
  loc[:,2]+=(1.-depth)*.014*curl**2
  verts=loc@m.T+anchor
  normals=(n/fit)@m.T;normals/=np.linalg.norm(normals,axis=1)[:,None]
  # Re-use that actor's actual hand tile in the unmodified clothing/skin atlas.
  # Planar dorsal mapping keeps the existing visual language and tint at cuff.
  uv=np.column_stack([.509+np.clip((u[:,0]+.047)/.107,0,1)*.105,.018+np.clip((u[:,1]+.017)/.18,0,1)*.213])
  # Subtle varying creases from the sculpt. Young actors do not inherit Mali's painted age spots.
  main=np.array([163.,113.,86.])/255.;srgb=np.where(c<=.0031308,c*12.92,1.055*np.maximum(c,0)**(1/2.4)-.055)
  factor=np.clip((srgb-main)*.65+np.array([.985,.978,.97]),.93,1.)
  tint.append(np.uint8(np.rint(factor*255)))
  js=np.zeros((len(v),4),np.uint8);js[:,0]=joint;ws=np.zeros((len(v),4));ws[:,0]=1
  off=sum(len(x) for x in comp['POSITION'])
  for k,ar in {'POSITION':verts,'NORMAL':normals,'TEXCOORD_0':uv,'JOINTS_0':js,'WEIGHTS_0':ws}.items():comp[k].append(ar)
  faces.append(f+off)
  print(role,'LR'[side>0],'cuff',np.round(anchor,4),'angle',round(angle,1),'new v/tri',len(v),len(f),'new dimensions XYZ',np.ptp(verts,axis=0).round(4))
 for k,pieces in comp.items():
  orig=g['accessors'][at[k]];new=put(g,b,np.concatenate(pieces),orig['type'],orig['componentType'],34962,k=='POSITION');g['accessors'][at[k]]=g['accessors'].pop()
  if orig.get('normalized'):g['accessors'][at[k]]['normalized']=True
 # VEC4 avoids the undefined 3-byte vertex stride of tightly-packed byte VEC3.
 cols=np.concatenate(tint);rgba=np.column_stack([cols,np.full(len(cols),255,np.uint8)])
 at['COLOR_0']=put(g,b,rgba,'VEC4',5121,34962);g['accessors'][at['COLOR_0']]['normalized']=True
 tri=np.concatenate(faces);put(g,b,tri.reshape(-1,1),'SCALAR',5125 if tri.max()>65535 else 5123,34963);g['accessors'][q['indices']]=g['accessors'].pop()
 # Repack only referenced views. Keeps the atlas + animation curves byte-for-byte,
 # and does not make users download the discarded palm meshes / original geometry twice.
 refs=[a for a in g['accessors']+g.get('images',[]) if 'bufferView' in a]
 used=sorted({a['bufferView'] for a in refs});table={old:new for new,old in enumerate(used)}
 buf=bytearray();views=[]
 for old in used:
  view=dict(g['bufferViews'][old]);start=view.get('byteOffset',0);sz=view['byteLength']
  buf.extend(bytes(-len(buf)%4));view['byteOffset']=len(buf);buf.extend(b[start:start+sz]);views.append(view)
 for a in refs:a['bufferView']=table[a['bufferView']]
 g['bufferViews']=views;b=buf
 b.extend(bytes(-len(b)%4));g['buffers'][0]['byteLength']=len(b);h=json.dumps(g,separators=(',',':'),ensure_ascii=False).encode();h+=b' '*(-len(h)%4)
 out.write_bytes(struct.pack('<4sII',b'glTF',2,28+len(h)+len(b))+struct.pack('<I4s',len(h),b'JSON')+h+struct.pack('<I4s',len(b),b'BIN\0')+b)
def main(src,dst):
 shapes={s:hand(s) for s in [-1,1]}
 for role in FITS:
  f='party_'+role+'.glb';adapt(role,Path(src)/f,Path(dst)/f,shapes)
if __name__=='__main__':main(*sys.argv[1:])
