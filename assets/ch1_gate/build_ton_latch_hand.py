"""Author Ton's wet-market latch grip in true metres: blender -b -P build_ton_latch_hand.py.
The hand is modelled for this 25 mm bar, not a scaled generic extended hand.
One continuous watertight skin with a closed grip and an articulated reach shape, baked colour and a hidden cuff join.
"""
from pathlib import Path
from math import sin,cos,pi,exp
import bpy,bmesh,mathutils,numpy as np,tempfile
from mathutils import Vector, Quaternion
D=Path(__file__).resolve().parent
MM=.001
def V(x): return Vector(x)
def g(x):return Vector((x[0],-x[2],x[1]))
def ig(x):return Vector((x[0],x[2],-x[1]))/MM
def unit(x):return V(x).normalized()
def smooth(q):return q*q*(3-2*q)
def cat(a,b,c,d,t):return .5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t*t*t)
bpy.ops.object.select_all(action="SELECT");bpy.ops.object.delete(use_global=False)
vs=[];fs=[];knuckles=[];nails=[]
def loft(data,ref=(1,0,0),squarish=.93,n=18):
    pts=[np.array(x,dtype=float) for x in data];curve=[]
    for i in range(len(pts)-1):
        for j in range(4):
            curve.append(cat(pts[max(0,i-1)],pts[i],pts[i+1],pts[min(i+2,len(pts)-1)],j/4))
    curve.append(pts[-1]);off=len(vs)
    for i,p in enumerate(curve):
        T=unit(curve[min(i+1,len(curve)-1)][:3]-curve[max(0,i-1)][:3])
        B=unit(V(ref)-T*V(ref).dot(T));N=T.cross(B).normalized()
        for k in range(n):
            a=k*2*pi/n;c=cos(a);s=sin(a)
            q=V(p[:3])+B*((1 if c>=0 else -1)*abs(c)**squarish*max(.1,p[3]))+N*((1 if s>=0 else -1)*abs(s)**squarish*max(.1,p[4]))
            vs.append(g(q)*MM)
    for i in range(len(curve)-1):
        for j in range(n):fs.append(tuple(off+k for k in (i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j)))
    fs.extend((tuple(off+j for j in reversed(range(n))),tuple(off+(len(curve)-1)*n+j for j in range(n))))
w=V((39,-48,85));axis=unit((.32,-.50,.80))
def A(p,a,b):return (*p,a,b)
# Palm transitions from the oval wrist to palm heel, metacarpals and knuckle arch.
loft([A(w+axis*6,29,18),A(w,29,18),A(w-axis*9,30,18.4),(32,-37,72,32.7,15.5),(25,-26,61,35.7,15.4),(16,-12,48,38,14.2),(9,3,37,39,13.1),(4,15,28,37.5,12.3),(.5,23,24,33.1,10.6),(-.7,25,22,27,7.2)],squarish=.79,n=40)
# Separate digital rays share a fleshy valley at the MCPs; vary lengths, width, bend, and spread.
# x at base, spread at fingertip, MCP y,z, clearance and thickness, angle/curl
for x,spread,ym,zm,rad,th,tail in [(-25,-5,24,27,22,8.3,0),(-7,-3,27,24,23,8.65,2),(12,1,25,26,21,7.9,1),(29,4,18,31,16,6.65,-5)]:
    p=[(x+2,ym-8,zm+7,th*1.08,th),(x,ym,zm,th*1.12,th*1.04),(x+spread*.25,ym+2,zm-8,th*.96,th*.94),(x+spread*.46,rad+2,5,th*.91,th*.88),(x+spread*.55,rad-1,-6,th*.96,th*.9),(x+spread*.62,rad-7,-13,th*.82,th*.81),(x+spread*.72,6,-18,th*.83,th*.76),(x+spread*.77,-1,-19,th*.87,th*.77),(x+spread*.87,-7,-16,th*.74,th*.67),(x+spread,-11+tail,-11.7,th*.70,th*.63),(x+spread,-12+tail,-9,th*.45,th*.40),(x+spread,-12.4+tail,-7.5,.8,.8)]
    # Fit the dorsal pair of pads to the actual forged 25 mm stock. Move
    # the bent segment, not the whole wrist. The small finger remains a
    # lighter hook at the outside curve, and the opposed thumb is unchanged.
    seat={-25:3.0,-7:3.5,12:2.4,29:0.0}[x]
    for k,falloff in [(2,.23),(3,.90),(4,1.),(5,.50)]:
        xx,yy,zz,ww,dd=p[k]
        p[k]=(xx,yy-seat*falloff,zz,ww,dd)
    loft(p,n=20);knuckles.append(V(p[1][:3]))
    nails.append((V(p[9][:3]),unit((.03,-.62,-.78)),unit((1,0,0)),th))
# Opposable thumb emerges from the radial edge of the palm, not from a sphere at the wrist.
thumb=[(9,-20,58,15,14.5),(-2,-22,50,14,13),(-10,-24,39,11.4,11),(-17,-25,29,10.3,9.8),(-24,-25.5,20,9.8,9.4),(-25.5,-24,12,8.7,8.0),(-23,-21,5,8.1,7.4),(-19,-18.5,.5,7.4,6.2),(-16.5,-17,-2.5,5.2,4.8),(-15,-16.6,-4,1,1)]
loft(thumb,ref=(0,1,0),n=22)
nails.append((V(thumb[7][:3]),unit((-.20,-.92,-.32)),unit((.78,-.34,.53)),8.8))
me=bpy.data.meshes.new("Ton_Right_Posed_Grip");me.from_pydata(vs,[],fs);me.update()
ob=bpy.data.objects.new("TonsRightHand",me);bpy.context.collection.objects.link(ob);bpy.context.view_layer.objects.active=ob;ob.select_set(True)
# Join intersections into a single sculpted skin. No separate finger primitives remain.
me.remesh_voxel_size=.00145;me.use_remesh_preserve_volume=True
bpy.ops.object.voxel_remesh()
sm=ob.modifiers.new("Skin join blend","SMOOTH");sm.factor=.62;sm.iterations=3;bpy.ops.object.modifier_apply(modifier=sm.name)
bm=bmesh.new();bm.from_mesh(ob.data)
cut=bmesh.ops.bisect_plane(bm,geom=list(bm.verts)+list(bm.edges)+list(bm.faces),dist=.000001,plane_co=g(w)*MM,plane_no=g(axis),clear_outer=True)
edges=[e for e in bm.edges if e.is_boundary]
if edges:bmesh.ops.holes_fill(bm,edges=edges,sides=0)
bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(ob.data);bm.free()
# Sculpt extensor ridges across the back, tapering into four distinct knuckle
# pads. They are shallow millimetre-scale deformations of the same skin, not
# detached tubes. Preserve the wrist mating surface and the grip clearances.
ob.data.update()
for vv in ob.data.vertices:
    p=ig(vv.co); nrm=ig(vv.normal).normalized();x,y,z=p
    if (p-w).dot(axis)>-6: continue
    dorsal=max(0,min(1,(nrm.dot(unit((.12,.64,.75)))-.45)/.45))
    if dorsal<.001: continue
    lift=0.
    for xt,skew in [(-25,-8),(-7,-2),(12,4),(29,8)]:
        t=(y+44)/68
        if 0<t<1 and z>15:
            xline=(1-t)*(39+skew)+t*xt
            lift+=.46*exp(-((x-xline)/3.35)**2)*sin(pi*t)**.72
        q=V((xt,25,27))
        lift+=.80*exp(-((x-q.x)/7.0)**2-((y-q.y)/6)**2-((z-q.z)/9)**2)
    vv.co+=vv.normal*(lift*MM*dorsal)
ob.data.update()
dc=ob.modifiers.new("Web silhouette LOD","DECIMATE");dc.ratio=.28;bpy.ops.object.modifier_apply(modifier=dc.name)
# A cut through a tangent edge can leave a submicron shard at the cuff. Strip
# that shard before UV unwrapping instead of relying on importer heuristics.
bm=bmesh.new();bm.from_mesh(ob.data)
remaining=set(bm.verts); components=[]
while remaining:
    v=remaining.pop(); chunk={v}; stack=[v]
    while stack:
        a=stack.pop()
        for edge in a.link_edges:
            other=edge.other_vert(a)
            if other in remaining:remaining.remove(other);chunk.add(other);stack.append(other)
    components.append(chunk)
for chunk in sorted(components,key=len,reverse=True)[1:]:
    bmesh.ops.delete(bm,geom=list(chunk),context='VERTS')
bmesh.ops.dissolve_degenerate(bm,dist=.00001,edges=list(bm.edges))
bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
bm.to_mesh(ob.data);bm.free();ob.data.validate(verbose=False,clean_customdata=False);ob.data.update()
bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=1.06,island_margin=.015);bpy.ops.object.mode_set(mode='OBJECT')
me=ob.data
for f in me.polygons:f.use_smooth=True
colors=me.color_attributes.new(name="TanSkin",type="FLOAT_COLOR",domain="POINT")
for vertex in me.vertices:
    p=ig(vertex.co);x,y,z=p
    n=ig(vertex.normal).normalized()
    kn=max(exp(-(p-k).length_squared/135) for k in knuckles)
    var=.5+.5*sin(x*.17+z*.06)*sin(y*.13-x*.035)
    dorsal=max(0.,min(1.,n.z*.76+n.y*.35))
    rgb=np.array([.266,.146,.095])*(.92+.071*var+.025*dorsal)
    rgb+=np.array([.010,-.007,-.007])*kn
    for center,normal,side,th in nails:
        q=p-center; nt=n.dot(normal)
        if nt<.4 or q.length>13: continue
        along=normal.cross(side).normalized()
        ellipse=(q.dot(side)/(th*.60))**2+(q.dot(along)/(th*.71))**2
        cov=max(0,min(1,(1.05-ellipse)*5))*max(0,min(1,(nt-.4)*2.5))
        rgb=(1-cov)*rgb+cov*np.array([.289,.177,.135])
    colors.data[vertex.index].color=(*rgb,1)
mat=bpy.data.materials.new("Ton wet-tan skin");mat.use_nodes=True;me.materials.clear();me.materials.append(mat)
nd=mat.node_tree.nodes;ln=mat.node_tree.links;out=nd.get("Material Output");bs=nd.get("Principled BSDF")
bs.inputs["Roughness"].default_value=.63
if "Specular IOR Level" in bs.inputs:bs.inputs["Specular IOR Level"].default_value=.27
col=nd.new("ShaderNodeVertexColor");col.layer_name="TanSkin"
em=nd.new("ShaderNodeEmission");ln.new(col.outputs[0],em.inputs[0]);ln.new(em.outputs[0],out.inputs["Surface"])
img=bpy.data.images.new("Ton grip skin",512,512,alpha=False)
tex=nd.new("ShaderNodeTexImage");tex.image=img;nd.active=tex
bpy.context.scene.render.engine='CYCLES';bpy.context.scene.cycles.device='CPU';bpy.context.scene.cycles.samples=1
bpy.ops.object.bake(type="EMIT",margin=5,use_clear=True)
with tempfile.TemporaryDirectory() as tmp:
    img.filepath_raw=tmp+"/ton_grip_skin.png";img.file_format="PNG";img.save();img.pack()
ln.new(bs.outputs[0],out.inputs["Surface"]);ln.new(tex.outputs[0],bs.inputs["Base Color"]);nd.remove(col);nd.remove(em);me.color_attributes.remove(colors)
# Fan out the attached finger section about a shared MCP axis without
# changing the shape of each fingertip. Feather the small crease at the
# root, but keep the whole distal finger rigid; assigning independent
# deformation by nearest vertex in a curled finger pinches the tips.
ob.shape_key_add(name="Basis")
open_shape=ob.shape_key_add(name="Reach")
hinge=V((0,24,27))
for vertex in me.vertices:
    q=ig(vertex.co)
    if q.z>50:continue
    bent=smooth(max(0.,min(1.,(49.-q.z)/26.)))
    # The opposing thumb lives on the underside and rotates out, rather
    # than being dragged along with the row of four fingers.
    thumb_mask=smooth(max(0.,min(1.,(-q.y-12.)/6.5)))*smooth(max(0.,min(1.,(-q.x-4.)/9.)))
    rows=hinge+Quaternion((1,0,0),1.04*bent)@(q-hinge)
    if thumb_mask>.0001:
        h=V((-6,-22,44))
        opposite=h+Quaternion((0,.88,.47),-.49*thumb_mask)@(q-h)
        rows=rows.lerp(opposite,thumb_mask)
    open_shape.data[vertex.index].co=g(rows)*MM
me.calc_loop_triangles();tris=len(me.loop_triangles)
bpy.ops.export_scene.gltf(filepath=str(D/"ton_latch_hand.glb"),export_format="GLB",use_selection=True,export_yup=True,export_morph=True,export_morph_normal=True)
print("TON_HAND_EXPORT",tris,"triangles",len(me.vertices),"vertices", (D/"ton_latch_hand.glb").stat().st_size,"bytes")
