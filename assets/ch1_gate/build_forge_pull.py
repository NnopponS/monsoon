"""Rebuild the game-scale, bolt-local market-gate pull: blender -b -P project/assets/ch1_gate/build_forge_pull.py"""
from pathlib import Path
from math import sin, cos, pi
import bpy

OUT = Path(__file__).resolve().with_name("forge_pull.glb")
OUT.parent.mkdir(parents=True,exist_ok=True)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
# Construct in game space; rotate coordinates into Blender, not via a node transform.
c=[]
def pt(x,z,tx,tz):
    c.append((x,z,tx,tz))
x0,x1,z0,z1,r,y = -.041,.049,.175,.204,.015,-.039
for i in range(5):
    pt(x0,z0+(z1-r-z0)*i/4,0,1)
for i in range(1,11):
    a=pi-pi*.5*i/10
    pt(x0+r+r*cos(a),z1-r+r*sin(a),sin(a),-cos(a))
for i in range(1,17):
    pt(x0+r+(x1-x0-2*r)*i/16,z1,1,0)
for i in range(1,11):
    a=pi/2-pi*.5*i/10
    pt(x1-r+r*cos(a),z1-r+r*sin(a),sin(a),-cos(a))
for i in range(1,5):
    pt(x1,z1-r-(z1-r-z0)*i/4,0,-1)
verts=[]; cols=[]; faces=[]; n=20
for i,(x,z,tx,tz) in enumerate(c):
    s=i/(len(c)-1)
    for k in range(n):
        a=2*pi*k/n
        # Beaten, slightly flattened stock with a gently irregular silhouette.
        def firm(q): return (1 if q>=0 else -1)*abs(q)**.87
        pat=(.5+.5*sin(a*3.0+11*s)*cos(a*2.0-17*s))
        end=.958 if i in (0,len(c)-1) else 1
        rod=.0125*end*(.983+.026*pat)
        radial=firm(cos(a))*rod
        verts.append((x-tz*radial,-(z+tx*radial),y+firm(sin(a))*rod*.965))
        # Repeated handling brightens only the center, slightly high on the front.
        mid=max(0,min(1,1-abs(.004-x)/.037))*max(0,min(1,(z-.188)/.016))
        rubbed=mid*max(0,.59+.36*cos(a)+.18*sin(a))*(.77+.23*pat)
        cols.append((.088+.108*rubbed+.014*pat,.073+.095*rubbed+.009*pat,.054+.085*rubbed+.005*pat,1.0))
for i in range(len(c)-1):
    for k in range(n):
        j=(k+1)%n
        faces.append((i*n+k,(i+1)*n+k,(i+1)*n+j,i*n+j))
faces += [tuple(range(n)),tuple((len(c)-1)*n+k for k in reversed(range(n)))]
mesh=bpy.data.meshes.new("BentStock");mesh.from_pydata(verts,[],faces);mesh.update()
obj=bpy.data.objects.new("MarketGateForgedGrip",mesh);bpy.context.collection.objects.link(obj)
for p in mesh.polygons: p.use_smooth=len(p.vertices)==4
# Bake color into an embedded tiny wear map, rather than depending on whether
# a target importer enables vertex colors for this material.
uv=mesh.uv_layers.new(name="ForgeWearUV")
for poly in mesh.polygons:
    sector=poly.index % n
    for li in poly.loop_indices:
        ri,ki=divmod(mesh.loops[li].vertex_index,n)
        u=ri/(len(c)-1); vv=ki/n
        if len(poly.vertices)==4 and sector==n-1 and ki==0: vv=1
        uv.data[li].uv=(u,vv)
import tempfile
with tempfile.TemporaryDirectory() as tmp:
    width,height=128,64
    img=bpy.data.images.new("OxidisedIronContactWear",width=width,height=height,alpha=False)
    pixels=[]
    for py in range(height):
        ak=(py+.5)*n/height
        k0=int(ak)%n; k1=(k0+1)%n; f=ak-int(ak)
        for px in range(width):
            r0f=(px+.5)*(len(c)-1)/width
            i0=int(r0f); i1=min(i0+1,len(c)-1); g=r0f-i0
            rgb=[(1-g)*((1-f)*cols[i0*n+k0][q]+f*cols[i0*n+k1][q])+g*((1-f)*cols[i1*n+k0][q]+f*cols[i1*n+k1][q]) for q in range(3)]
            pixels.extend((*rgb,1.))
    # Byte images store sRGB-encoded pixel channel values.
    for i,x in enumerate(pixels):
        if i%4!=3: pixels[i]=1.055*(x**(1/2.4))-.055 if x>.0031308 else 12.92*x
    img.pixels.foreach_set(pixels);img.filepath_raw=tmp+"/blackened_iron.png";img.file_format="PNG";img.save();img.pack()
m=bpy.data.materials.new("Worn blackened market iron");m.use_nodes=True;m.use_backface_culling=True
bs=m.node_tree.nodes.get("Principled BSDF")
bs.inputs["Metallic"].default_value=.57;bs.inputs["Roughness"].default_value=.49
v=m.node_tree.nodes.new("ShaderNodeTexImage");v.image=img
m.node_tree.links.new(v.outputs["Color"],bs.inputs["Base Color"]);mesh.materials.append(m)
bpy.context.view_layer.objects.active=obj;obj.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(OUT),export_format="GLB",use_selection=True,export_yup=True)
print("EXPORTED",len(verts),len(faces),OUT.stat().st_size,OUT)
