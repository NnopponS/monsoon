"""Shared connected-hand topology, frozen for the three party character fits. Source: Mali study.
Geometry uses anatomical hand-space dimensions in millimetres, returns rest vertices and normals.
"""
import numpy as np
import vtk
from vtk.util.numpy_support import numpy_to_vtk,vtk_to_numpy
from scipy.ndimage import gaussian_filter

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
    return vertices,normals,f,color
