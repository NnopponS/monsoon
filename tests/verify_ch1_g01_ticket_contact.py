"""Check the actual triangles of G01's right hand against its original ticket plane.
Units printed are millimetres. Contact measurements are z-rays through finite
rendered pad areas, not distances from animation markers or bounding boxes.
"""
import argparse,json,struct,sys
from pathlib import Path
import numpy as np
from scipy.spatial import ConvexHull
def read(path):
 b=Path(path).read_bytes();s=struct.unpack_from('<I',b,12)[0];g=json.loads(b[20:20+s]);buf=b[28+s:]
 def acc(i):
  a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];n={'VEC3':3,'VEC2':2,'SCALAR':1}[a['type']]
  return np.frombuffer(buf,dtype={5126:'<f4',5125:'<u4',5123:'<u2'}[a['componentType']],count=n*a['count'],offset=v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,n).copy()
 p=g['meshes'][3]['primitives'][0];v=acc(p['attributes']['POSITION']);f=acc(p['indices']).reshape(-1,3);paper=v[:236];paper=paper[np.abs(paper[:,2]-.418)<1e-6];assert len(paper)==8
 # Authored 236 source vertices are original upper arm, sleeve, paper, printed ink;
 # final island is the actual recreated hand. They are never merged into paper.
 return v[f[(f>=236).all(1)]].astype(float),ConvexHull(paper[:,:2]).equations,float(paper[0,2])
def intersections(tri,xy):
 q=np.asarray(xy);a,b,c=tri[:,0,:2],tri[:,1,:2],tri[:,2,:2]
 den=(b[:,0]-a[:,0])*(c[:,1]-a[:,1])-(b[:,1]-a[:,1])*(c[:,0]-a[:,0])
 good=np.abs(den)>1e-11
 a,b,c,den,ti=a[good],b[good],c[good],den[good],tri[good]
 u=((q[0]-a[:,0])*(c[:,1]-a[:,1])-(q[1]-a[:,1])*(c[:,0]-a[:,0]))/den
 v=((b[:,0]-a[:,0])*(q[1]-a[:,1])-(b[:,1]-a[:,1])*(q[0]-a[:,0]))/den
 mask=(u>=0)&(v>=0)&(u+v<=1)
 return np.unique(np.round(ti[:,0,2][mask]+u[mask]*(ti[:,1,2]-ti[:,0,2])[mask]+v[mask]*(ti[:,2,2]-ti[:,0,2])[mask],8))
def eval_hand(path):
 tri,edges,z=read(path);mm=1000;inside=lambda xy:np.all(edges[:,:2]@xy+edges[:,2]<0)
 # Interior intersections are obtained directly from the skin triangles that cross
 # the fixed paper plane, including a midpoint in case only the segment cuts in.
 depths=[]
 for f in tri:
  cut=[]
  for a,b in zip(f,np.roll(f,-1,axis=0)):
   if (a[2]-z)*(b[2]-z)<0:cut.append(a[:2]+(b[:2]-a[:2])*(z-a[2])/(b[2]-a[2]))
  if len(cut)>=2:
   for xy in [cut[0],cut[1],(cut[0]+cut[1])*.5]:
    margin=-(edges[:,:2]@xy+edges[:,2]).max();depths.append(float(margin*mm))
 worst=max([0]+depths)
 # Use adjacent distal patches, physically opposed with a slight lateral overlap;
 # readable free fingers are not forced onto the card.
 for name,point in [('legacy thumb',(.291,-.126)),('legacy index',(.299,-.144)),('opposed thumb',(.313,-.153)),('opposed index',(.303,-.1535))]:
  print(name,'center ray intersections relative to paper, signed mm:',np.round((intersections(tri,point)-z)*1000,3).tolist())
 results=[]
 for label,cxy,front in [('thumb',(.313,-.153),True),('index',(.303,-.1535),False)]:
  patch=[]
  for dx in np.linspace(-.002,.002,9):
   for dy in np.linspace(-.002,.002,9):
    xy=np.array(cxy)+[dx,dy];assert inside(xy)
    hits=intersections(tri,xy)
    for low,high in zip(hits[::2],hits[1::2]):
     side=(low+high)*.5>z
     if side==front:patch.append(((low-z) if front else (z-high))*mm)
  aa=np.array(patch)
  # Conservative count: no patch should need displacement/clipping to pass.
  near=aa[(aa>=-.35)&(aa<=1.1)]
  best=float(min(aa,key=abs)) if len(aa) else float('inf')
  results.append((label,best,len(near),len(aa)))
 print('contact (min |signed gap| mm, samples within -0.35..+1.1 mm, sampled pad hits):',results)
 print('max paper-edge incursion of any skin-plane intersection:',round(worst,3),'mm')
 for label,best,n,total in results:assert n>=10,f'{label} not resting against paper'
 assert worst<=.75,'skin pierces paper interior'
 return results,worst
if __name__=='__main__':eval_hand(sys.argv[1])
