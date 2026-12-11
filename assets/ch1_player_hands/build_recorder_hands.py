"""Two authored 1:1 adult hands fitted to the Chapter 1 instrument casting.
Run blender -b -P build_recorder_hands.py. All dimensional decisions below in mm.
Exports an actual 32-bone rest-pose rig with skinned finger chains; no duplicate skin.
"""
import bpy,bmesh,numpy as np,tempfile
from math import sin,cos,pi,exp
from mathutils import Vector
from pathlib import Path
P=Path(__file__).resolve().parent
def g(a):return Vector((a[0],-a[2],a[1]))*.001
def inv(a):return np.array([a[0],a[2],-a[1]])*1000.
def unit(a):
 a=np.array(a,float);return a/max(1e-9,np.linalg.norm(a))
def cat(a,b,c,d,t):return .5*(2*b+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t*t*t)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
# Build the contact fixture from the exact bevels, rails and casting, never
# from a bounding box. Work in the recorder's own glTF frame, in mm.
from mathutils.bvhtree import BVHTree
def tree(objects):
 vs=[];fs=[]
 for obj in objects:
  if obj.type!='MESH':continue
  me=obj.data;me.calc_loop_triangles();ofs=len(vs);vs.extend(obj.matrix_world@vx.co for vx in me.vertices);fs.extend(tuple(ofs+vi for vi in tri.vertices) for tri in me.loop_triangles)
 return BVHTree.FromPolygons(vs,fs,all_triangles=True)
before=set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=str(P.parent/'models/weapons/reel_recorder.glb'))
fixture_nodes=set(bpy.data.objects)-before
fixture=tree([ob for ob in fixture_nodes if not ob.name.startswith('Icosphere')])
for ob in fixture_nodes:bpy.data.objects.remove(ob,do_unlink=True)
def fall(x,a,b):
 t=np.clip((x-a)/(b-a),0.,1.);return 1.-t*t*(3.-2.*t)
def fit_pad_surfaces(ob,sign,yoff):
 ref=tree([ob]); me=ob.data
 # axis, direction away from fixture, centre in transverse axes, footprint radii.
 # Distal finger sections flex against the back guard, not the recessed plastic.
 back=[(135.,-12.,16.,7.),(133.,-29.,16.,6.8),(135.,-47.,16.,6.7),(140.,-64.,14.,6.4)]
 front=[(134.,-13.0 if sign>0 else -16.7,13.,8.8)]
 side=[(-13.,-7.,7.4,13.),(-30.,-13.,7.4,13.),(-48.,-17.,7.6,13.),(-65.,-19.,7.5,13.),(-65.,17.,10.5,15.)]
 def cast(t,o,dir):
  a=t.ray_cast(g(o),g(dir).normalized(),.50)[0]
  return None if a is None else inv(a)
 original=np.array([inv(vv.co)for vv in me.vertices]);delta=np.zeros_like(original)
 for vi,pt in enumerate(original):
  x,y,z=pt; rel=abs(x); yy=y-yoff
  for ax,away,spec,uv in [(2,-1,back,(rel,yy)),(2,1,front,(rel,yy)),(0,sign,side,(yy,z))]:
   if (ax==2 and ((away<0 and z>-29) or (away>0 and z<32))) or (ax==0 and rel<154):continue
   cu,cv,ru,rv=min(spec,key=lambda q:((uv[0]-q[0])/q[2])**2+((uv[1]-q[1])/q[3])**2)
   d=((uv[0]-cu)/ru)**2+((uv[1]-cv)/rv)**2
   if d>2.85:continue
   weight=fall(d,.64,2.85)
   outward=np.zeros(3);outward[ax]=away
   origin=pt.copy(); origin[ax]=away*260.
   hit=cast(fixture,origin,-outward)
   if hit is None:continue
   origin=hit-outward*22.
   pad=cast(ref,origin,outward)
   if pad is None or abs(pad[ax]-hit[ax])>23:continue
   old=(pad[ax]-hit[ax])*away
   # A sliver of daylight toward the footprint boundary, with 0.45–1.5mm
   # at the compliant centre. Preserve both outer surface and skin volume.
   gap=(.95 if ax==2 else .75)+1.35*min(d,1.6)
   amount=np.clip(gap-old,-8.0,12.0)*weight
   delta[vi,ax]+=amount*away
 # Blend the correction field, not the posed hand mesh, to retain knuckle webs.
 adj=[[] for _ in me.vertices]
 for e in me.edges:
  a,b=e.vertices;adj[a].append(b);adj[b].append(a)
 for it in range(2):
  delta=np.array([.76*value+.24*np.mean(delta[adj[i]],axis=0) if adj[i] else value for i,value in enumerate(delta)])
 for vt,pp,dd in zip(me.vertices,original,delta):vt.co=g(pp+dd)
 me.update()
sk=bpy.data.armatures.new("RecorderHands32");arm=bpy.data.objects.new("RecorderGripRig",sk);bpy.context.collection.objects.link(arm)
def material(name,rgb,r):
 m=bpy.data.materials.new(name);m.use_nodes=True;b=m.node_tree.nodes['Principled BSDF'];b.inputs['Base Color'].default_value=(*rgb,1);b.inputs['Roughness'].default_value=r;b.inputs['Specular IOR Level'].default_value=.28; return m
skin=material('Ton | warm umber skin',(.32,.18,.12),.65);nail=material('Ton | trimmed nails',(.32,.194,.151),.58)
# Tiny embedded albedo with restrained pores and directional skin folds; no large coloured noise.
rng=np.random.default_rng(326);W=256;yy,xx=np.mgrid[:W,:W];ang=2*pi
creases=np.maximum(0,np.cos(ang*(yy*10/W+.09*np.sin(ang*(xx*2+yy)/W)+.18*np.sin(ang*xx/W))))**17
signal=(1+.021*rng.normal(size=(W,W))-.053*creases+.014*np.sin(ang*(xx+yy)/W))
raw=np.ones((W,W,4));raw[:,:,:3]=signal[:,:,None]*np.array([.64,.487,.396]);img=bpy.data.images.new("Ton recorder skin albedo",W,W,alpha=False);img.pixels.foreach_set(raw.astype(np.float32).ravel())
with tempfile.TemporaryDirectory() as t:
 img.filepath_raw=t+'/ton_recorder_skin.png';img.file_format='PNG';img.save();img.pack()
tex=skin.node_tree.nodes.new('ShaderNodeTexImage');tex.image=img;skin.node_tree.links.new(tex.outputs[0],skin.node_tree.nodes['Principled BSDF'].inputs['Base Color'])
allobj=[];bones={}
for sign,suf in [(1,'R'),(-1,'L')]:
 v=[];f=[];nails=[];jointlines={}
 yoff=0 if sign==1 else -10
 def world(p):return np.array([sign*p[0],p[1]+yoff,p[2]])
 w=np.array([190.,-103.,62.]);axis=unit((.27,-.75,.60))
 def loft(rows,ref,n=20,powr=.90):
  rows=np.array(rows,float);cs=[]
  for i in range(len(rows)-1):
   for j in range(4):cs.append(cat(rows[max(0,i-1)],rows[i],rows[i+1],rows[min(i+2,len(rows)-1)],j/4))
  cs.append(rows[-1]);off=len(v)
  for i,row in enumerate(cs):
   T=unit(cs[min(i+1,len(cs)-1)][:3]-cs[max(0,i-1)][:3]);B=unit(ref-np.dot(ref,T)*T);N=np.cross(T,B)
   for k in range(n):
    a=ang*k/n;c=cos(a);s=sin(a);p=row[:3]+B*(np.sign(c)*abs(c)**powr*max(.1,row[3]))+N*(np.sign(s)*abs(s)**powr*max(.1,row[4]));v.append(g(world(p)))
  for i in range(len(cs)-1):
   for k in range(n):f.append(tuple(off+j for j in (i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k)))
  f.extend((tuple(off+k for k in reversed(range(n))),tuple(off+(len(cs)-1)*n+k for k in range(n))))
 def A(p,r,d):return [*p,r,d]
 # Dorsal surface sits beyond +X case face; the inside pad rests at x=163 mm.
 loft([A(w+axis*6,29,18),A(w,29,18),A(w-axis*10,30,18.5),[181,-78,41,34,18.9],[181,-68,31,37.4,18.4],[180.5,-57,20,39.7,17.4],[180,-48,8.5,38,16.3],[178.5,-43,1,35,14.3],[176,-39,-8,31,10.7],[175,-39,-12,25.7,6]],np.array([0.,.88,.40]),n=32,powr=.78)
 digits=[('Index',-16,9,9.1,0),('Middle',-33,1,9.1,6),('Ring',-51,-3,8.45,3),('Pinky',-68,-7,7.35,-3)]
 for name,y,z,rad,reach in digits:
  # Distinct joints only; pads lie behind the casting and thumb is on the glazed front.
  shift=(0 if sign==1 else (-2 if name=='Index' else 1))
  rows=[[177,y-4,z+8,rad*1.11,rad*1.05],[178,y,z,rad*1.13,rad],[175.5,y+3,z-10,rad,rad*.91],[173,y+4,-24,rad*.93,rad*.88],[171,y+5,-37,rad*.98,rad*.92],[166.7,y+5.5,-46,rad*.88,rad*.80],[158,y+5+shift,-51.8,rad*.85,rad*.77],[148,y+4+shift,-53,rad*.82,rad*.79],[138-reach/2,y+4+shift,-52.4,rad*.76,rad*.73],[132-reach,y+4+shift,-50.3,rad*.67,rad*.63],[128-reach,y+3.8+shift,-49.5,rad*.48,rad*.46],[126.7-reach,y+3.8+shift,-49.2,.65,.65]]
  loft(rows,np.array([0.,1.,.12]),n=18);points=[world(rows[k][:3]) for k in [1,4,7,10]];jointlines[name]=points
  nails.append((world(rows[9][:3]),np.array([-.18*sign,.04,-.98]),rad))
 # Visible thumb meets the front bezel; its terminal pad lies just proud of z=49 mm.
 # Left thumb is set a little lower, complementing the below-case support.
 th=[(176,-66,39,14,12),(173,-56,45,13,11.5),(169,-46,48,11.6,10.8),(163,-37,52,10.2,9.7),(156,-27,54.8,9.6,8.6),(150,-20,55.8,9.2,8.0),(142,-16,56.4,8.2,7.6),(135,-13.2,55.8,7.8,7.2),(129,-12,55.4,5.5,5.6),(126,-11.5,55.1,.9,.9)]
  # build thumb unique to each side to avoid symmetric display poses
 th=[(x+(1 if sign<0 else 0), y-(4*(i/(len(th)-1)) if sign<0 else 0),z,*wd) for i,(x,y,z,*wd) in enumerate(th)]
 loft(th,np.array([.22,.92,.07]),n=22);jointlines['Thumb']=[world(np.array(th[k][:3])) for k in [1,3,5,8]]
 nails.append((world(th[7][:3]),np.array([0,.12,.993]),8.5))
 me=bpy.data.meshes.new('RecorderHand'+suf);me.from_pydata(v,[],f);me.update();ob=bpy.data.objects.new('RecorderPalm'+suf,me);bpy.context.collection.objects.link(ob);bpy.context.view_layer.objects.active=ob;ob.select_set(True)
 me.remesh_voxel_size=.00165;bpy.ops.object.voxel_remesh()
 sm=ob.modifiers.new("Smooth webbing","SMOOTH");sm.factor=.64;sm.iterations=3;bpy.ops.object.modifier_apply(modifier=sm.name)
 bm=bmesh.new();bm.from_mesh(ob.data);wa=world(w);ad=np.array((sign*axis[0],axis[1],axis[2]))
 bmesh.ops.bisect_plane(bm,geom=list(bm.verts)+list(bm.edges)+list(bm.faces),dist=.000001,plane_co=g(wa),plane_no=g(ad).normalized(),clear_outer=True)
 edges=[e for e in bm.edges if e.is_boundary]
 if edges:bmesh.ops.holes_fill(bm,edges=edges,sides=0)
 bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(ob.data);bm.free()
 dc=ob.modifiers.new("Web LOD","DECIMATE");dc.ratio=.17;bpy.ops.object.modifier_apply(modifier=dc.name)
 bm=bmesh.new();bm.from_mesh(ob.data);bmesh.ops.dissolve_degenerate(bm,edges=list(bm.edges),dist=.00002)
 rem=set(bm.verts);parts=[]
 while rem:
  h=rem.pop();comp={h};stack=[h]
  while stack:
   h=stack.pop()
   for edge in h.link_edges:
    b=edge.other_vert(h)
    if b in rem:rem.remove(b);comp.add(b);stack.append(b)
  parts.append(comp)
 for comp in sorted(parts,key=len,reverse=True)[1:]:bmesh.ops.delete(bm,geom=list(comp),context='VERTS')
 bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(ob.data);bm.free();me=ob.data;me.validate();me.update()
 # Shallow pads over the metacarpal heads merge with the dorsal plane, not floating parts.
 for vert in me.vertices:
  p=inv(vert.co);x,y,z=p;x*=sign;y-=yoff
  if (p-wa).dot(ad)>-5 or x<178:continue
  amount=0
  for _,dy,dz,_,_ in digits:
   u=max(0,min(1,(z+3)/50));line=dy+(u**1.3)*(-74-dy)*.80
   amount+=1.15*exp(-((y-line)/3.2)**2)*max(0.,sin(pi*u))**.74
  vert.co+=vert.normal*amount*.001*max(0,inv(vert.normal)[0]*sign/1000)
 me.update()
 # Only subdivide coarse pad triangles facing the rear guard and front bezel;
 # the smooth silhouette/arm still uses the original browser-budget topology.
 bm=bmesh.new();bm.from_mesh(me);edges=[]
 for ed in bm.edges:
  mid=inv((ed.verts[0].co+ed.verts[1].co)*.5);x,y,z=mid
  if .0028<ed.calc_length() and (116<abs(x)<157 and (z<-40 or (z>41 and -44<y<4))):edges.append(ed)
 if edges:bmesh.ops.subdivide_edges(bm,edges=edges,cuts=1,use_grid_fill=True)
 polys=[face for face in bm.faces if len(face.verts)>3]
 if polys:bmesh.ops.poke(bm,faces=polys,center_mode="MEAN_WEIGHTED")
 bm.to_mesh(me);bm.free();me.update()
 for _ in range(3):fit_pad_surfaces(ob,sign,yoff)
 # The stamped rail ends asymmetrically beside two pads. Round the pad's
 # contour across that abrupt metal lip rather than stamping the sharp step
 # into skin. Local fit compensates for triangulated interpolation there.
 for vv in me.vertices:
  x,y,z=inv(vv.co); xx=abs(x)
  if z>-37:continue
  xx0,yy0,dx,dy,lift=(129.5,-38.5,4.8,9.6,3.95) if sign<0 else (143.3,-12.,3.8,6.2,2.58)
  amt=lift*exp(-((xx-xx0)/dx)**2-((y-yy0)/dy)**2)
  vv.co+=g((0,0,-amt*float(fall(z,-41.,-37.))))
 me.update()
 me.materials.append(skin);me.materials.append(nail);uv=me.uv_layers.new(name="SkinUV")
 for poly in me.polygons:
  poly.use_smooth=True;normal=unit(inv(poly.normal));center=inv(poly.center)
  for tip,normal_dir,rad in nails:
   delta=center-tip;dp=np.dot(delta,normal_dir)
   if np.linalg.norm(delta-normal_dir*dp)<rad*.65 and normal.dot(normal_dir)>.6 and 0<dp<rad*1.1:poly.material_index=1
  for li in poly.loop_indices:
   p=inv(me.vertices[me.loops[li].vertex_index].co);u=(p[0]*.65+p[2])*.022;vv=(p[1]+p[2]*.23)*.022;uv.data[li].uv=(u,vv)
 wr='Wrist_'+suf;bones[wr]=(world(w),world(np.array([177,-42,0])),None)
 for name,points in jointlines.items():
  for k in range(3):bones[name+'_'+str(k+1)+'_'+suf]=(points[k],points[k+1],wr if k==0 else name+'_'+str(k)+'_'+suf)
 allobj.append((ob,wr,suf));ob.select_set(False)
# Weights use distances to actual phalanges. The per-hand wrist/skin is connected through flexion.
bpy.context.view_layer.objects.active=arm;arm.select_set(True);bpy.ops.object.mode_set(mode='EDIT')
for name,(a,b,parent) in bones.items():
 bo=sk.edit_bones.new(name);bo.head=g(a);bo.tail=g(b)
 if parent: bo.parent=sk.edit_bones[parent]
bpy.ops.object.mode_set(mode='OBJECT')
for ob,wr,suf in allobj:
 keys=[k for k in bones if k.endswith('_'+suf)];groups={k:ob.vertex_groups.new(name=k) for k in keys}
 for vt in ob.data.vertices:
  p=inv(vt.co);scores=[]
  for k in keys:
   a,b,_=bones[k];u=b-a;t=np.clip(np.dot(p-a,u)/np.dot(u,u),0,1);d=np.linalg.norm(p-a-t*u)
   w=2.10*exp(-(d/30)**2) if k==wr else 2.80*exp(-(d/9.8)**2)
   scores.append((w,k))
  top=sorted(scores,reverse=True)[:4];tot=sum(w for w,k in top)
  for w,k in top:groups[k].add([vt.index],w/max(1e-8,tot),'REPLACE')
 ob.parent=arm;mod=ob.modifiers.new("Hand articulation","ARMATURE");mod.object=arm
bpy.ops.object.select_all(action='DESELECT');arm.select_set(True)
for ob,_,_ in allobj:ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(P/'recorder_grips.glb'),export_format='GLB',use_selection=True,export_yup=True)
print('RECORDER_GRIPS',[(o.name,len(o.data.vertices)) for o,_,_ in allobj],len(bones),(P/'recorder_grips.glb').stat().st_size)
