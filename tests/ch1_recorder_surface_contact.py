"""Direct renderer geometry fixture, in metric recorder space. Run:
blender -b --python-exit-code 1 -P tests/ch1_recorder_surface_contact.py -- /absolute/path/to/project
Positive separation = air between skin and hardware, negative = penetration.
""" 
import bpy,sys,os,math,json
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from pathlib import Path
from statistics import median
records=[];base=Path(sys.argv[-1]);bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
def g(a):return Vector((a[0],-a[2],a[1]))*.001
def inv(a):return [a.x*1000,a.z*1000,-a.y*1000]
def bvh(obj):
 v=[];t=[]
 for o in obj:
  m=o.data;m.calc_loop_triangles();off=len(v);v.extend(o.matrix_world@x.co for x in m.vertices);t.extend(tuple(off+k for k in f.vertices)for f in m.loop_triangles)
 return BVHTree.FromPolygons(v,t,all_triangles=True)
def imp(p):
 old=set(bpy.data.objects);bpy.ops.import_scene.gltf(filepath=str(p));return [o for o in set(bpy.data.objects)-old if o.type=='MESH' and not o.name.startswith('Icosphere')]
case=imp(base/'assets/models/weapons/reel_recorder.glb'); hands=imp(base/'assets/ch1_player_hands/recorder_grips.glb')
c=bvh(case)
for so in ['L','R']:
 h=bvh([o for o in hands if o.name=='RecorderPalm'+so]); s=1 if so=='R' else -1;yo=0 if s==1 else -10
 for name,x,y,z,dir in [('thumb',134,-13 if s==1 else -16.7,0,-1),('index',139,-12,0,1),('middle',134,-29,0,1),('ring',135,-47,0,1),('pinky',140,-64,0,1)]:
  dd=g((0,0,dir)).normalized();gaps=[];surf=[]
  for dx in range(-4,5,2):
   for dy in range(-3,4,1):
    px=(x+dx)*s;py=y+yo+dy
    p,n,i,d=c.ray_cast(g((px,py,-dir*200)),dd,.4)
    if p is None:continue
    zh=inv(p)[2]
    # Ray hits the hand from its inner side. Start well within case to capture slight penetrating pads.
    q,nn,ii,dist=h.ray_cast(g((px,py,zh+dir*23)),-dd,.08)
    if q is None:continue
    gap=(inv(q)[2]-zh)*(-dir);gaps.append(gap);surf.append(zh)
  if gaps:records.append((so,name,len(gaps),round(min(gaps),2),round(median(gaps),2),round(max(gaps),2)))
  if gaps:print('CONTACT',so,name,'n',len(gaps),'min/p50/max',tuple(round(i,2) for i in(min(gaps),median(gaps),max(gaps))),'backfront',sorted(set(round(x,1)for x in surf)))
 for name,y,z in [('index-side',-13,-7),('middle-side',-30,-13),('ring-side',-48,-17),('pinky-side',-65,-19),('palm-side',-65,17)]:
  dd=g((-s,0,0)).normalized();gaps=[]
  for dy in range(-3,4):
   for dz in range(-3,4,2):
    py=y+yo+dy;pz=z+dz
    p,n,_,_=c.ray_cast(g((s*240,py,pz)),dd,.4)
    if p is None:continue
    xs=inv(p)[0];q,nn,_,_=h.ray_cast(g((xs-s*25,py,pz)),-dd,.08)
    if q is not None:gaps.append((inv(q)[0]-xs)*s)
  if gaps:records.append((so,name,len(gaps),round(min(gaps),2),round(median(gaps),2),round(max(gaps),2)))
  if gaps:print("SIDE",so,name,tuple(round(k,2)for k in(min(gaps),median(gaps),max(gaps))))

assert len(records)==20, records
for so,n,count,low,mid,high in records:
 assert count>=26 and low>=-1.5 and 0<=mid<=2.8 and high<=4.0, (so,n,count,low,mid,high)
print('SURFACE CONTACT PASS',sum(x[2] for x in records),'rays across',len(records),'patches')
