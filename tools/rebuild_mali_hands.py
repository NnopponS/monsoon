"""Localized GLB surgery: replace Mali's two hand surfaces, keep rig and animation accessors intact.
Usage: python rebuild_mali_hands.py ORIGINAL_mali.glb NEW_mali.glb
numpy, scipy, Pillow and VTK 9; all geometry original. Coordinates in millimetres until export.
"""
import io,json,struct,sys
from pathlib import Path
import numpy as np
import vtk
from vtk.util.numpy_support import numpy_to_vtk,vtk_to_numpy
from scipy.ndimage import gaussian_filter
from PIL import Image

def smin(a,b,k=3.5):
    return np.minimum(a,b)-np.maximum(k-np.abs(a-b),0)**2/(4*k)
def ell(u,v,w,c,r):
    return (np.sqrt(((u-c[0])/r[0])**2+((v-c[1])/r[1])**2+((w-c[2])/r[2])**2)-1.)*min(r)
def sweep(x,y,z,a,b,r0,r1):
    a,b=np.asarray(a),np.asarray(b);axis=b-a
    t=np.clip(((x-a[0])*axis[0]+(y-a[1])*axis[1]+(z-a[2])*axis[2])/np.dot(axis,axis),0,1)
    return np.sqrt((x-a[0]-t*axis[0])**2+(y-a[1]-t*axis[1])**2+(z-a[2]-t*axis[2])**2)-(r0+t*(r1-r0))
def hand(side):
    # u: radial/thumb side; v: wrist to fingertips; w: outside/back of hand.
    spacing=1.65
    xx=np.arange(-55,72,spacing);yy=np.arange(-29,175,spacing);zz=np.arange(-47,32,spacing)
    u,v,w=np.meshgrid(xx,yy,zz,indexing='ij')
    # Continuous wrist and metacarpals. Width, depth and centre vary along the palm;
    # the metacarpal arc is slightly lower toward the little finger, not a rectangle.
    v0=v-.07*u
    stations=[-18,-9,0,17,35,57,72,78,83,88]
    ru=np.interp(v0,stations,[10,23,27,28,33,36,35,32,22,3])
    rw=np.interp(v0,stations,[8,14,16,17,16.5,14,12,10,8,2])
    centerw=np.interp(v0,[-18,0,30,60,88],[0,0,0,-1,-3])
    body=np.maximum((np.sqrt((u/ru)**2+((w-centerw)/rw)**2)-1)*rw,np.maximum(-19-v0,v0-89))
    body=smin(body,ell(u,v,w,(16,38,-8),(17,32,13)),4.5)
    body=smin(body,ell(u,v,w,(-16,40,-6),(14,32,11)),3.5)
    fingers=[]
    for i,(base,start,length,r,spread) in enumerate([(24,73,69,8.1,6),(8,77,72,8.3,.5),(-9,74,66,7.8,-2.5),(-25,68,54,6.6,-5)]):
        curl=(1 if side>0 else 1.20)*[.77,.94,1.12,1.32][i]
        pts=np.array([[base,start,-1],[base+.32*spread,start+.35*length,-2.6*curl],[base+.72*spread,start+.67*length,-8.0*curl],[base+spread,start+.87*length,-13*curl],[base+spread,start+length,-19*curl]])
        rad=np.array([r,r*.92,r*.83,r*.77,r*.65])
        finger=sweep(u,v,w,pts[0],pts[1],rad[0],rad[1])
        for k in range(1,4):finger=smin(finger,sweep(u,v,w,pts[k],pts[k+1],rad[k],rad[k+1]),1.5)
        body=smin(body,finger,np.maximum(.01,4*np.clip((94-v)/14,0,1)))
        # Structure comes from low dorsal knuckles and tapered metacarpal ridges, not sphere joints.
        body=smin(body,ell(u,v,w,(base*.79,start-14,8),(3.2,16,3.7)),2.0)
        fingers.append((pts,rad))
    thumb=np.array([[21,28,-5],[31,42,-8],[39,51,-14],[47,61,-21],[50,73,-24]])*np.array([1,1,1 if side>0 else 1.12])
    rad=np.array([12.,10,8.5,7.6,6.3])
    thumbfield=sweep(u,v,w,thumb[0],thumb[1],rad[0],rad[1])
    for k in range(1,4):thumbfield=smin(thumbfield,sweep(u,v,w,thumb[k],thumb[k+1],rad[k],rad[k+1]),1.6)
    body=smin(body,thumbfield,4.2)
    fingers.append((thumb,rad))
    img=vtk.vtkImageData();img.SetDimensions(len(xx),len(yy),len(zz));img.SetSpacing(spacing,spacing,spacing);img.SetOrigin(xx[0],yy[0],zz[0]);img.GetPointData().SetScalars(numpy_to_vtk(gaussian_filter(body.astype('f4'),.55).ravel(order='F'),deep=True))
    march=vtk.vtkFlyingEdges3D();march.SetInputData(img);march.SetValue(0,0);march.ComputeNormalsOff();march.Update()
    dec=vtk.vtkQuadricDecimation();dec.SetInputConnection(march.GetOutputPort());dec.SetTargetReduction(.925);dec.VolumePreservationOn();dec.Update()
    bn=vtk.vtkPolyDataNormals();bn.SetInputConnection(dec.GetOutputPort());bn.SplittingOff();bn.AutoOrientNormalsOn();bn.ConsistencyOn();bn.ComputePointNormalsOn();bn.Update()
    poly=bn.GetOutput();p=vtk_to_numpy(poly.GetPoints().GetData()).copy();n=vtk_to_numpy(poly.GetPointData().GetNormals()).copy();f=vtk_to_numpy(poly.GetPolys().GetConnectivityArray()).reshape(-1,3).copy()
    U,V,W=p.T; shade=np.zeros(len(p))
    # Use the same sRGB flesh tone as her sleeve-cuff skin. Broad sun spots and fine
    # flexion creases are subordinate to the silhouette. Nails are painted into the
    # dorsal tips; no floating nail submeshes or duplicated old fingers.
    tone=np.repeat(np.array([[163.,113.,86.]]),len(p),axis=0)
    for cu,cv,sz in [(9,43,2.9),(-18,57,2.2),(17,58,1.8),(-14,25,2.2),(3,29,1.3),(22,29,1.5)]:
        shade-=8*np.exp(-((U-cu)/sz)**2-((V-cv)/(sz*.82))**2)*np.clip((W-2)/8,0,1)
    for k,(pts,rr) in enumerate(fingers):
        for q in (1,2):
            cx,cy,cz=pts[q];shade-=9*np.exp(-((V-cy-.08*(U-cx)**2)/1.1)**2-((U-cx)/(rr[q]*.82))**2)*np.clip((W-cz)/rr[q],0,1)
        a,b=pts[3:5];fwd=b-a;fwd=fwd/np.linalg.norm(fwd);across=np.array([1.,0,0]);across-=fwd*(across@fwd);across/=np.linalg.norm(across)
        dorsal=np.cross(across,fwd);t=b-fwd*3;d=p-t
        nail=np.clip((1.-((d@across)/(rr[-1]*.73))**2-((d@fwd)/(rr[-1]*1.1))**2)*3,0,1)*np.clip((d@dorsal-1.9)/2,0,1)
        tone+=(np.array([183,140,119])-tone)*nail[:,None]*.9
    tone+=shade[:,None]
    # Store material vertex colours in LINEAR RGB per glTF; input palette is sRGB.
    tone=np.clip(tone/255.,0,1);color=np.where(tone<=.04045,tone/12.92,((tone+.055)/1.055)**2.4)
    theta=np.deg2rad(22 if side<0 else 31)
    basis=np.array([[0,0,float(side)],[np.sin(theta),-np.cos(theta),0],[-np.cos(theta),-np.sin(theta),0]])
    anchor=np.array([-.2359731,.8940676,-.08251166]) if side<0 else np.array([.24967508,.8940409,-.13892424])
    vertices=(p@basis.T)*.001+anchor;normals=n@basis.T
    if np.linalg.det(basis)<0:f=f[:,::-1]
    # Match the measured oval cross-section at the last existing forearm ring.
    # A short overlap stays inside the arm instead of protruding as a rectangular lip.
    dy=vertices[:,1]-anchor[1];q=np.clip((dy+.028)/.028,0,1);q=q*q*(3-2*q)
    xz=vertices[:,[0,2]]-anchor[[0,2]]
    radius=np.array([.0267,.03165])
    rho=np.linalg.norm(xz/radius,axis=1)
    desired=np.maximum(.10,.963*(1-np.maximum(dy,0)/.023))
    conform=xz*(desired/np.maximum(rho,1e-6))[:,None]
    vertices[:,[0,2]]=anchor[[0,2]]+xz*(1-q[:,None])+conform*q[:,None]
    vertices[:,1]=anchor[1]+np.minimum(dy,0)+np.maximum(dy,0)*.3
    norms=np.zeros_like(vertices);weighted=np.cross(vertices[f[:,1]]-vertices[f[:,0]],vertices[f[:,2]]-vertices[f[:,0]])
    for col in range(3):np.add.at(norms,f[:,col],weighted)
    normals=norms/np.maximum(np.linalg.norm(norms,axis=1,keepdims=True),1e-15)
    return vertices,normals,f,color
def main(src,dst):
    b=Path(src).read_bytes();n=struct.unpack_from('<I',b,12)[0];g=json.loads(b[20:20+n]);buf=bytearray(b[28+n:])
    def ar(i):
        a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];k={'VEC3':3,'VEC4':4,'VEC2':2,'SCALAR':1}[a['type']];dt={5121:'u1',5126:'<f4',5123:'<u2'}[a['componentType']];return np.frombuffer(bytes(buf),dt,count=a['count']*k,offset=v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,k)
    def add(a,comp,kind,target,bounds=False):
        a=np.asarray(a,dtype={5121:'u1',5123:'<u2',5126:'<f4'}[comp]);raw=a.tobytes();buf.extend(bytes(-len(buf)%4));off=len(buf);buf.extend(raw)
        g['bufferViews'].append({'buffer':0,'byteOffset':off,'byteLength':len(raw),'target':target})
        acc={'bufferView':len(g['bufferViews'])-1,'componentType':comp,'count':len(a),'type':kind}
        if bounds:acc.update(min=a.min(axis=0).reshape(-1).tolist(),max=a.max(axis=0).reshape(-1).tolist())
        g['accessors'].append(acc);return len(g['accessors'])-1
    mesh=g['meshes'][0]
    if len(mesh['primitives'])!=3:raise ValueError('Requires ORIGINAL Mali source. Do not stack revisions.')
    j=ar(3);w=ar(4);idx=j[np.arange(len(w)),w.argmax(1)]
    sourcehand=np.isin(idx,[8,15]);removed=0
    for pr in mesh['primitives']:
        f=ar(pr['indices']).reshape(-1,3);mask=sourcehand[f].all(axis=1)
        assert not np.any(sourcehand[f].any(axis=1)^mask), 'unexpected shared boundary'
        removed+=mask.sum()
        if mask.any():pr['indices']=add(f[~mask].ravel(),5123,'SCALAR',34963)
    assert removed>300
    # Godot Compatibility and native linear renderers must both sample colour
    # as *albedo texture*, just as the original forearm does, not COLOR_0.
    palette=np.zeros((4,256,3),dtype=np.uint8);tone=np.array([163,113,86]);nail=np.array([183,140,119])
    for k in range(256):
        col=tone-(128-k)*.09 if k<=128 else tone+(nail-tone)*(k-128)/127
        palette[:,k]=np.clip(np.round(col),0,255).astype(np.uint8)
    im=io.BytesIO();Image.fromarray(palette).save(im,format="PNG");texbytes=im.getvalue()
    buf.extend(bytes(-len(buf)%4));off=len(buf);buf.extend(texbytes)
    g['bufferViews'].append({'buffer':0,'byteOffset':off,'byteLength':len(texbytes)})
    g['images'].append({'name':'Mali hand painted skin palette','mimeType':'image/png','bufferView':len(g['bufferViews'])-1})
    g['samplers'].append({'magFilter':9729,'minFilter':9729,'wrapS':33071,'wrapT':33071})
    g['textures'].append({'sampler':len(g['samplers'])-1,'source':len(g['images'])-1})
    g['materials'].append({'name':'Mali | work-worn hands','pbrMetallicRoughness':{'baseColorTexture':{'index':len(g['textures'])-1},'metallicFactor':0,'roughnessFactor':.85}})
    for side,joint in [(-1,8),(1,15)]:
        v,n,f,c=hand(side);js=np.zeros((len(v),4),'u1');js[:,0]=joint;ws=np.zeros((len(v),4));ws[:,0]=1
        red=np.where(c[:,0]<.0031308,c[:,0]*12.92,1.055*c[:,0]**(1/2.4)-.055)*255
        ix=np.where(red<163,128+(red-163)/.09,128+(red-163)*127/20)
        uv=np.stack([(np.clip(ix,0,255)+.5)/256,np.full(len(ix),.5)],axis=1)
        attrs={'POSITION':add(v,5126,'VEC3',34962,True),'NORMAL':add(n,5126,'VEC3',34962),'TEXCOORD_0':add(uv,5126,'VEC2',34962),'JOINTS_0':add(js,5121,'VEC4',34962),'WEIGHTS_0':add(ws,5126,'VEC4',34962)}
        mesh['primitives'].append({'attributes':attrs,'indices':add(f.ravel(),5123,'SCALAR',34963),'material':len(g['materials'])-1})
        print(('L','R')[side>0],len(v),len(f),'verts/tri; bounds',v.min(0),v.max(0))
    print('Detached original wrist-weighted faces:',removed)
    buf.extend(bytes(-len(buf)%4));g['buffers'][0]['byteLength']=len(buf);h=json.dumps(g,separators=(',',':'),ensure_ascii=False).encode();h+=b' '*(-len(h)%4);out=struct.pack('<4sII',b'glTF',2,28+len(h)+len(buf))+struct.pack('<I4s',len(h),b'JSON')+h+struct.pack('<I4s',len(buf),b'BIN\x00')+buf;Path(dst).write_bytes(out)
if __name__=='__main__':main(*sys.argv[1:])
