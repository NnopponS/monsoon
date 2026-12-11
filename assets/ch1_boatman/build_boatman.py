import struct,json,numpy as np, pathlib as P
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
# Rebuild with: python build_boatman.py /path/to/authorized/cast_variants/driver.glb
import sys,hashlib
src=P.Path(sys.argv[1])
assert hashlib.sha256(src.read_bytes()).hexdigest()=='ef918a592f69e3f344f4737c1f8c2b6ea15c3e62328ae1d681ed39c1806fbd62'
b=src.read_bytes();js=struct.unpack_from('<I',b,12)[0];j=json.loads(b[20:20+js]);bin=b[28+js:]
def acc(n):
 a=j['accessors'][n]; v=j['bufferViews'][a['bufferView']];dt={5126:'<f4',5123:'<u2',5125:'<u4',5121:'<u1'}[a['componentType']]; dim={'VEC3':3,'VEC2':2,'SCALAR':1,'VEC4':4}[a['type']];return np.frombuffer(bin,dt,count=a['count']*dim,offset=v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,dim)
vs=acc(0);tri=acc(5).reshape(-1,3);# use identical positions merge for UV seams
uv=acc(2); uvi,ids=np.unique(vs.round(5),axis=0,return_inverse=True);t=ids[tri]; adj=coo_matrix((np.ones(t.size),(t.flatten(),np.roll(t,1,axis=1).flatten())),shape=(len(uvi),len(uvi)));n,lab=connected_components(adj,directed=False);groups=lab[ids[tri[:,0]]]
# Remove conductor cap, shoulder boards, shoulder bag/strap, insignia and uniform stripes.
drop={12,14,15,16,19,32,33,37,76,78,80,82,84,86,87,88}
buf=bytearray(bin)
def put(data,kind,typ,target):
 while len(buf)%4:buf.append(0)
 payload=data.tobytes(); vi=len(j['bufferViews']);j['bufferViews'].append(dict(buffer=0,byteOffset=len(buf),byteLength=len(payload),target=target));buf.extend(payload)
 j['accessors'].append(dict(bufferView=vi,componentType=kind,count=len(data),type=typ));return len(j['accessors'])-1
p=j['meshes'][0]['primitives'][0]; p['indices']=put(tri[~np.isin(groups,list(drop))].flatten().astype('<u2'),5123,'SCALAR',34963)
col=np.ones((len(vs),4),'<f4')
# Vertex color modulation preserves the original woven portrait atlas; tide-soaked hem,
# blue-black trousers, desaturated skin, irregular patina rather than uniform recoloring.
for i in range(n):
 c=np.unique(tri[groups==i]); x,y,z=vs[c].T
 if i in {0,1,3,9,10,11,20,21,30,45,49,50,51,53,54,55,56,59,60,68,69,85,89,90,91,92}:
  dye=np.array([.42,.56,.56]); h=np.clip((y-.95)*2.2,0,1); pat=.60+.32*h+.08*np.sin(x*43+z*18)*np.cos(y*14)
 elif i in {13,26,27,28,65,66,67}: dye=np.array([.41,.38,.35]);pat=.76+.12*np.cos(x*40+y*9)
 elif y.mean()<.2: dye=np.array([.44,.47,.44]);pat=.91
 else: dye=np.array([.65,.71,.69]);pat=.88
 col[c,:3]=np.asarray(pat)[...,None]*dye
p['attributes']['COLOR_0']=put(col,5126,'VEC4',34962)
# Curl existing index/middle/ring/little fingers into palms. Preserve rig weights.
out=vs.copy()
for bits,side in [([4,5,6,7],1),([95,96,97,98],-1)]:
 for i in bits:
  c=np.unique(tri[groups==i]);q=out[c].copy();base=q[:,1].max();delta=np.maximum(base-q[:,1],0);t=np.minimum(delta/.063,1)
  out[c,0]+=side*.026*(1-np.cos(t*2.3));out[c,1]+=.034*t*t
p['attributes']['POSITION']=put(out.astype('<f4'),5126,'VEC3',34962)
j['accessors'][-1].update(min=out.min(0).tolist(),max=out.max(0).tolist())
j['materials'][0]['name']='Deckhand | soaked indigo cotton and silt'
j['materials'][0]['pbrMetallicRoughness']['roughnessFactor']=.6
# Dye cloth with a dedicated wet-cotton material (not a global skin tint).
# Preserve the original face atlas and the faint weave, changing only fabric faces.
import copy
clothgroups={0,1,3,9,10,11,20,21,30,45,49,50,51,53,54,55,56,59,60,68,69,85,89,90,91,92}
clothprim=copy.deepcopy(p);clothmat=copy.deepcopy(j['materials'][0]);clothmat['name']='Rain-darkened indigo; uneven wet cotton'
clothmat['pbrMetallicRoughness'].update(baseColorFactor=[.22,.25,.31,1.],roughnessFactor=.49)
clothprim['indices']=put(tri[np.isin(groups,list(clothgroups))].flatten().astype('<u2'),5123,'SCALAR',34963)
p['indices']=put(tri[~np.isin(groups,list(clothgroups|drop))].flatten().astype('<u2'),5123,'SCALAR',34963)
clothprim['material']=len(j['materials']);j['materials'].append(clothmat);j['meshes'][0]['primitives'].append(clothprim)
# New pha khao ma work sash. Donor torso retained, checks woven in two
# directions and the knot/tail included in the same skinned garment.
from PIL import Image
import io,math
tw=192
a=np.indices((tw,tw))
base=np.zeros((tw,tw,3),float)+[94,58,53]
base+=(a[0]%48<17)[:,:,None]*np.array([19,14,9])
base+=(a[1]%48<17)[:,:,None]*np.array([-22,-6,1])
base+=(a[0]%48<3)[:,:,None]*np.array([51,47,34])
base+=(a[1]%48<3)[:,:,None]*np.array([42,42,30])
base+=np.where((a[0]+a[1])%3==0,6.,-2.)[:,:,None]
im=io.BytesIO();Image.fromarray(np.clip(base,0,255).astype(np.uint8)).save(im,'PNG')
payload=im.getvalue()
while len(buf)%4:buf.append(0)
v=len(j['bufferViews']);j['bufferViews'].append(dict(buffer=0,byteOffset=len(buf),byteLength=len(payload)));buf.extend(payload)
im_id=len(j['images']);j['images'].append(dict(name='hauler woven check',mimeType='image/png',bufferView=v));tex=len(j['textures']);j['textures'].append(dict(source=im_id));mi=len(j['materials']);j['materials'].append(dict(name='Woven rust-and-rice work sash',pbrMetallicRoughness=dict(baseColorTexture=dict(index=tex),metallicFactor=0,roughnessFactor=.88),doubleSided=True))
V=[];N=[];U=[];F=[]
def piece(rows):
 start=len(V);w=len(rows[0])
 for row in rows:
  for pt,nor,uv in row:V.append(pt);N.append(nor/np.linalg.norm(nor));U.append(uv)
 for y in range(len(rows)-1):
  for x in range(w-1):
   n=start+y*w+x;F.extend([n,n+1,n+w,n+1,n+w+1,n+w])
ds=[]
for k in range(9):
 q=k/8;row=[]
 for i in range(65):
  th=i*math.tau/64;c=math.cos(th);s=math.sin(th)
  rip=.004*math.sin(q*5*math.pi+.55*math.sin(th*4))
  fx=math.copysign(abs(c)**.80,c);fz=math.copysign(abs(s)**.80,s)
  row.append(((.005+(.174+q*.015+rip)*fx, .952+.113*q+.018*c+.006*math.sin(th*3+q),-.002+(.134-.012*q+rip)*fz),np.array([c,.03*math.sin(q*5*math.pi),s]),(i/64*3,q*.37)))
 ds.append(row)
piece(ds)
ds=[]
for k in range(15):
 t=k/14;row=[]
 for i in range(9):
  q=i/8;s=(q-.5)*(.086-.016*t)
  row.append(((.148+.022*math.sin(t*2.6)+s*.55,1.015-t*.265+.013*math.sin(q*2.7+t*4),-.089-.042*math.sin(t*2.9)+s+.008*math.sin(q*math.tau*2+t)),np.array([.72,.06,-.70]),(q*.28,t*.9)))
 ds.append(row)
piece(ds)
ds=[]
for k in range(13):
 t=k/12*math.pi;row=[]
 for i in range(25):
  a=i/24*math.tau;rad=.040*(1+.10*math.sin(3*a));n=np.array([math.sin(t)*math.cos(a),math.cos(t),math.sin(t)*math.sin(a)])
  row.append(((.151+rad*n[0],1.01+.033*n[1],-.090+.045*n[2]),n,(i/24*.48,k/12*.26)))
 ds.append(row)
piece(ds)
vs0=np.array(V,'<f4');idx=put(vs0,5126,'VEC3',34962);j['accessors'][idx].update(min=vs0.min(0).tolist(),max=vs0.max(0).tolist())
ws=np.zeros((len(V),4),'<f4');ws[:,0]=1
attrs=dict(POSITION=idx,NORMAL=put(np.array(N,'<f4'),5126,'VEC3',34962),TEXCOORD_0=put(np.array(U,'<f4'),5126,'VEC2',34962),JOINTS_0=put(np.zeros((len(V),4),'<u2'),5123,'VEC4',34962),WEIGHTS_0=put(ws,5126,'VEC4',34962))
j['meshes'][0]['primitives'].append(dict(attributes=attrs,indices=put(np.array(F,'<u2'),5123,'SCALAR',34963),material=mi))

j.pop('animations',None)
j['nodes'][0]['name']='BoatHauler';j['nodes'][1]['name']='HaulerWorkClothes'
j['buffers'][0]['byteLength']=len(buf); raw=json.dumps(j,separators=(',',':')).encode()
raw+=b' '*(-len(raw)%4);buf.extend(b'\x00'*(-len(buf)%4))
total=28+len(raw)+len(buf)
P.Path(__file__).with_name('boat_hauler.glb').write_bytes(struct.pack('<4sII',b'glTF',2,total)+struct.pack('<I4s',len(raw),b'JSON')+raw+struct.pack('<I4s',len(buf),b'BIN\x00')+buf)
