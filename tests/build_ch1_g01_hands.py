"""Rebuild G01's two hand surfaces in place from the original v2 GLB.
Usage: python tests/build_ch1_g01_hands.py original.glb output.glb
All six original scene nodes, animation channels, ticket, clothes, face and maps
are retained. Inputs and measurements in glTF meters; numpy/scipy/VTK required.
"""
import argparse,struct,json
from pathlib import Path
import numpy as np
from scipy.sparse.csgraph import connected_components
from scipy.sparse import coo_matrix
from scipy.interpolate import PchipInterpolator
from vtkmodules.vtkCommonDataModel import vtkImageData
from vtkmodules.vtkFiltersCore import vtkFlyingEdges3D,vtkQuadricDecimation,vtkPolyDataNormals
from vtkmodules.util.numpy_support import numpy_to_vtk,vtk_to_numpy
V=lambda *xs:np.asarray(xs,dtype=float)
def unit(v):return v/np.linalg.norm(v)
def join_field(a,b,k):
 h=np.clip(.5+.5*(b-a)/k,0,1)
 return b*(1-h)+a*h-k*h*(1-h)
def distline(q,a,b,r,s):
 d=b-a
 t=np.clip(np.sum((q-a)*d,axis=-1)/float(d@d),0.,1.)
 return np.linalg.norm(q-a-t[...,None]*d,axis=-1)-(r+t*(s-r))
def hand(k):
 # Local hand coordinate frame: x across the knuckles toward the thumb,
 # y from wrist toward middle fingertip, z across palm thickness.
 if k==0:
  w=V(-.116,-.490,-.079);up=unit(V(-.37,-.924,-.094));wide=unit(V(-.927,.37,-.035))
 else:
  w=V(.224,-.170,.335);up=unit(V(.42,-.30,.855));wide=unit(V(.918,0,-.39))
 wide=unit(wide-up*(wide@up));dors=unit(np.cross(wide,up))
 if k==0 and dors[2]<0:dors=-dors
 if k==3 and dors[1]<0:dors=-dors
 B=np.stack([wide,up,dors],axis=0)
 organs=[];tips=[]
 def tube(points,radii):
  cc=np.asarray(points);rr=np.asarray(radii)
  # Sampling an anatomically curved phalanx, not a straight five-ray fan.
  t=np.r_[0.,np.cumsum(np.linalg.norm(np.diff(cc,axis=0),axis=1))]
  t/=t[-1];ts=np.linspace(0.,1.,max(6,len(cc)*2))
  cc2=PchipInterpolator(t,cc,axis=0)(ts);rr2=PchipInterpolator(t,rr)(ts)
  organs.append(('tube',cc2,rr2))
 def ellipse(c,axes):organs.append(('ell',np.asarray(c),np.asarray(axes)))
 # Heel enters existing wrist cap; the narrower neck turns into thenar +
 # hypothenar pads and an asymmetrical metacarpal arch.
 ellipse((0,.014,0),(.029,.036,.021))
 ellipse((-.002,.044,.000),(.038,.050,.018))
 ellipse((.021,.046,-.005),(.022,.037,.016))
 ellipse((-.024,.046,-.003),(.017,.036,.015))
 ellipse((0,.073,.000),(.040,.028,.014))
 for u in [.029,.009,-.011,-.029]:ellipse((u,.078,.005),(.012,.019,.013))
 if k==0:
  for i,(x,sy,le) in enumerate([(.029,.080,.075),(.009,.085,.084),(-.012,.083,.078),(-.030,.076,.062)]):
   off=[.005,.003,-.003,-.009][i];curl=[.014,.021,.025,.028][i]
   points=[(x,sy,0),(x+off*.3,sy+le*.38,.003),(x+off*.65,sy+le*.67,-curl*.29),(x+off,sy+le*.91,-curl*.68),(x+off*.75,sy+le,-curl)]
   radius=[.010,.0102,.0092,.0080][i];tube(points,[radius,radius*.9,radius*.73,radius*.63,radius*.50]);tips.append(np.array(points[-1]))
  thumb=[(.022,.027,-.002),(.039,.046,-.009),(.047,.063,-.016),(.052,.074,-.022),(.049,.085,-.026)]
  tube(thumb,[.014,.012,.010,.008,.0065]);tips.append(np.array(thumb[-1]))
 else:
  # Paper is only a single surface at z=.418. The four fingers stay
  # on the rear while the thumb comes up around its physical bottom edge.
  # Explicit rear and front pads remain distinct (no welded-through-paper hand).
  def L(x):return (np.asarray(x)-w)@B.T
  paths=[
   [( .290,-.197,.399),(.296,-.180,.4080),(.301,-.163,.4100),(.303,-.1535,.41190)],
   [( .272,-.202,.409),(.274,-.192,.4130),(.271,-.179,.4120),(.269,-.165,.4090)],
   [( .251,-.206,.412),(.250,-.210,.4245),(.249,-.200,.4370),(.250,-.190,.4400)],
   [( .230,-.205,.413),(.229,-.215,.4245),(.228,-.213,.4340),(.231,-.206,.4390)]]
  for i,(x,y) in enumerate([(.029,.080),(.009,.084),(-.012,.081),(-.030,.074)]):
   root=w+np.array((x,y,0))@B
   pp=[L(p) for p in [root]+paths[i]];r=[.0097,.0099,.0093,.0075][i]
   tube(pp,[r,r*.91,r*.80,r*.67,r*.60]);tips.append(pp[-1])
  thumb=[(.022,.025,.000),(.040,.046,.004),L((.295,-.188,.382)),L((.311,-.183,.404)),
         L((.317,-.180,.421)),L((.317,-.171,.429)),L((.315,-.161,.4265)),L((.313,-.153,.42430))]
  tube(thumb,[.0145,.012,.011,.0091,.0081,.0072,.0064,.006]);tips.append(np.asarray(thumb[-1]))
 # Smooth continuous fingertip pads and visible knuckle structure, no floating
 # fingernail cards or separate beads.
 lo=np.array([-.082,-.033,-.080]); hi=np.array([.094,.211,.081]);sp=.0021
 if k==3:lo=np.array([-.095,-.033,-.090]);hi=np.array([.106,.196,.090])
 nx,ny,nz=np.ceil((hi-lo)/sp).astype(int)+1
 zz,yy,xx=np.ogrid[:nz,:ny,:nx]
 q=np.stack(np.broadcast_arrays(lo[0]+xx*sp,lo[1]+yy*sp,lo[2]+zz*sp),axis=-1)
 field=np.full(q.shape[:-1],1.)
 for organ_id,(kind,a,b) in enumerate(organs):
  if kind=='ell':
   z=(q-a)/b;n=np.linalg.norm(z,axis=-1);h=np.linalg.norm(z/b,axis=-1);dd=(n-1)*n/np.maximum(h,1e-8)
  else:
   dd=np.full(field.shape,1.)
   for j in range(len(a)-1):dd=np.minimum(dd,distline(q,a[j],a[j+1],b[j],b[j+1]))
  field=join_field(field,dd,.00035 if k==3 and organ_id==len(organs)-1 else .003)
 im=vtkImageData();im.SetDimensions(int(nx),int(ny),int(nz));im.SetSpacing(sp,sp,sp);im.SetOrigin(*lo);im.GetPointData().SetScalars(numpy_to_vtk(field.astype('f4').ravel(),deep=1))
 contour=vtkFlyingEdges3D();contour.SetInputData(im);contour.SetValue(0,0);contour.ComputeNormalsOff();contour.Update()
 dec=vtkQuadricDecimation();dec.SetInputConnection(contour.GetOutputPort());dec.SetTargetReduction(max(0.,1.0-2150/contour.GetOutput().GetNumberOfPolys()));dec.VolumePreservationOn();dec.Update()
 normal=vtkPolyDataNormals();normal.SetInputConnection(dec.GetOutputPort());normal.SplittingOff();normal.ConsistencyOn();normal.AutoOrientNormalsOn();normal.Update();m=normal.GetOutput()
 loc=vtk_to_numpy(m.GetPoints().GetData());nv=vtk_to_numpy(m.GetPointData().GetNormals());ix=vtk_to_numpy(m.GetPolys().GetConnectivityArray()).reshape(-1,3)
 if np.linalg.det(B)<0:ix=ix[:,[0,2,1]]
 world=w+loc@B;norm=nv@B
 # Same original skin atlas tile used by the forearm and legacy fingers.
 uv=np.c_[.526+np.clip((loc[:,0]+.061)/.133,0,1)*.166,.764+np.clip((loc[:,1]+.02)/.208,0,1)*.210]
 return world,norm,uv,ix,np.array(tips)@B+w
def patch(src,dst):
 raw=src.read_bytes();l=struct.unpack_from('<I',raw,12)[0];g=json.loads(raw[20:20+l]);buf=bytearray(raw[28+l:]); retained={}
 def get(i):
  a=g['accessors'][i];bv=g['bufferViews'][a['bufferView']];d={5126:'<f4',5123:'<u2',5125:'<u4'}[a['componentType']];c={'SCALAR':1,'VEC3':3,'VEC2':2}[a['type']];return np.frombuffer(buf,dtype=d,offset=bv.get('byteOffset',0)+a.get('byteOffset',0),count=c*a['count']).reshape(-1,c).copy()
 def acc(v,typ,c,target):
  buf.extend(b'\0'*(-len(buf)%4));at=len(buf);arr=np.ascontiguousarray(v,dtype={5126:'<f4',5125:'<u4'}[c]);buf.extend(arr.tobytes())
  g['bufferViews'].append(dict(buffer=0,byteOffset=at,byteLength=arr.nbytes,target=target))
  a=dict(bufferView=len(g['bufferViews'])-1,componentType=c,count=len(arr),type=typ)
  if typ=='VEC3':a.update(min=arr.min(0).tolist(),max=arr.max(0).tolist())
  g['accessors'].append(a);return len(g['accessors'])-1
 for k in [0,3]:
  pr=g['meshes'][k]['primitives'][0];pts=get(pr['attributes']['POSITION']);normal=get(pr['attributes']['NORMAL']);uv=get(pr['attributes']['TEXCOORD_0']);tri=get(pr['indices']).reshape(-1,3)
  u,inv=np.unique(pts.round(5),axis=0,return_inverse=True);a,b,c=inv[tri].T;_,group=connected_components(coo_matrix((np.ones(3*len(a)),(np.r_[a,b,c],np.r_[b,c,a])),shape=(len(u),len(u))),directed=False);lab=group[inv].ravel()
  # Original shoulder / jacket / bare forearm and original paper + ink are
  # retained exactly, never re-exporting the other geometry or animations.
  keep=np.isin(lab,[6,7,8] if k==0 else [0,1,2,3,5,7,9,11,13,15]);valid=keep[tri].all(1)
  if (len(set(lab))!= (9 if k==0 else 16)):raise ValueError('wrong G01 input (expected legacy v2 hand)')
  local_remap=np.cumsum(keep)-1
  oldp,oldn,oldu,oldi=pts[keep],normal[keep],uv[keep],local_remap[tri[valid]]
  p,n,tc,ix,tips=hand(k)
  pr['attributes']={'POSITION':acc(np.vstack([oldp,p]),'VEC3',5126,34962),'NORMAL':acc(np.vstack([oldn,n]),'VEC3',5126,34962),'TEXCOORD_0':acc(np.vstack([oldu,tc]),'VEC2',5126,34962)}
  pr['indices']=acc(np.r_[oldi,ix+len(oldp)].reshape(-1),'SCALAR',5125,34963)
  print(g['meshes'][k]['name'],len(p),'new hand vertices;',len(ix),'triangles')
 buf.extend(b'\0'*(-len(buf)%4));g['buffers'][0]['byteLength']=len(buf)
 j=json.dumps(g,separators=(',',':'),ensure_ascii=False).encode();j+=b' '*(-len(j)%4);out=struct.pack('<4sII',b'glTF',2,28+len(j)+len(buf))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(buf),b'BIN\0')+buf;dst.write_bytes(out)
if __name__=='__main__':
 parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('src',type=Path);parser.add_argument('dst',type=Path);a=parser.parse_args();patch(a.src,a.dst)
