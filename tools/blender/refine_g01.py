"""Blender 4.3: rebuild the existing G01 silhouette at original gameplay scale.

blender -b --python tools/blender/refine_g01.py -- INPUT.glb OUTPUT.glb
The original hips, feet, neckline and height provide the proportions. The
scene faces +Y in Blender. All new surfaces and the small ambient loop are
original; no orphaned portrait textures or third-party meshes are reused.
"""
import math as M
import sys
import random
import bmesh
import bpy
import numpy as np
from mathutils import Vector

source, output = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=source)
for mark in ("head", "hip", "skirt", "haircap"):
    if not bpy.data.objects.get(mark):
        raise ValueError(f"Unexpected G01 source: missing {mark}")
# Read the existing silhouette datum before replacing geometry. A large scale
# mismatch belongs in level design, not in a silent mesh export.
old = [o.matrix_world @ Vector(c) for o in bpy.context.scene.objects
       if o.type == "MESH" for c in o.bound_box]
height = max(v.z for v in old)
assert 1.70 < height < 1.90, height
for ob in list(bpy.context.scene.objects):
    bpy.data.objects.remove(ob, do_unlink=True)

def mat(name, rgb, rough, texture=None):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*rgb, 1)
    m.use_nodes = True
    p = m.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value = (*rgb, 1)
    p.inputs["Roughness"].default_value = rough
    if texture:
        n = m.node_tree.nodes.new("ShaderNodeTexImage")
        n.image = texture
        m.node_tree.links.new(n.outputs["Color"], p.inputs["Base Color"])
    return m

def cloth(hemline=True):
    # One small packed atlas: ink/indigo cotton, fine vertical yarn, wringing
    # stains, silt tide line and a faded double woven border. No painted light.
    n = 384 if hemline else 256
    y, x = np.mgrid[0:n, 0:n] / n
    rng = np.random.default_rng(61)
    wav = np.sin(2*M.pi*(4*x+.18*np.sin(18*y))) * np.sin(11*y+9*x)
    reeds = .95 + .055*np.sin(2*M.pi*151*x) + .025*np.sin(2*M.pi*117*y)
    wet = .88 + .095*wav + .055*np.sin(21*x+12*y)
    hem = np.exp(-((y-.076-.012*np.sin(19*x))/.08)**2)
    border = np.exp(-((y-.12)/.007)**2) + .63*np.exp(-((y-.147)/.005)**2)
    if not hemline:
        hem *= .23
        border *= 0
    pixels = np.ones((n,n,4), dtype=np.float32)
    for i,(base,dirt,ink) in enumerate(zip((.30,.36,.38),(.115,.064,.026),(.12,.09,.04))):
        pixels[:,:,i] = base*reeds*wet + hem*dirt + border*ink + rng.normal(0,.008,(n,n))
    im = bpy.data.images.new("G01 · dyed cotton and silt",n,n,alpha=False)
    im.pixels.foreach_set(pixels.ravel())
    im.update()
    im.pack()
    return im

wrap = mat("G01 | soaked indigo cotton", (.10,.13,.14),.70,cloth())
bodice = mat("G01 | field blouse cotton", (.10,.13,.14),.73,cloth(False))
sleeves = mat("G01 | damp sleeves",(.073,.103,.111),.74)
seam = mat("G01 | faded seam thread",(.101,.111,.105),.67)
skin = mat("G01 | rain-cooled complexion",(.215,.219,.178),.59)
lips = mat("G01 | lips and eyes",(.065,.059,.052),.58)
hair = mat("G01 | wetted black hair",(.021,.019,.017),.53)
locks = mat("G01 | water-raked strands",(.028,.024,.020),.49)

def face_texture():
    n=384
    yy,xx=np.mgrid[0:n,0:n]/n
    a=np.where(xx>.5,xx-1,xx)
    # Across the forehead staining is faint; the mouth, sockets and waterline
    # carry the age and immersion without turning the face into a white mask.
    light=np.exp(-(a/.16)**2)
    stain=.17*np.exp(-((yy-.13)/.15)**2)*(.55+.43*np.cos(a*71+yy*9))
    eyes=sum((.19 if s<0 else .27)*np.exp(-((a-s*.078)/.036)**2-((yy-(.54+.009*s))/.051)**2) for s in (-1,1))
    temples=.092*np.exp(-((np.abs(a)-.15)/.036)**2-((yy-.49)/.34)**2)
    cheek=.038*np.sin(8*yy+20*a)*np.exp(-((yy-.40)/.18)**2)
    damp=.019*np.cos(19*a+3*np.sin(8*yy))*np.exp(-((yy-.33)/.16)**2)
    noise=.024*np.sin(xx*171+yy*81)*np.sin(yy*99-xx*42)
    noise+=.019*np.sin(72*xx+29*yy) + .014*np.sin(88*xx-69*yy)
    tex=np.ones((n,n,4),dtype=np.float32)
    for i,c in enumerate((.49,.49,.414)):
        tex[:,:,i]=c+.025*light - stain - eyes-temples+noise+cheek+damp
    im=bpy.data.images.new("G01 face · submerged silt",n,n,alpha=False)
    im.pixels.foreach_set(np.clip(tex,0,1).ravel()); im.update(); im.pack()
    return im

face_skin=mat("G01 | face with silt and shadow",(.35,.37,.32),.55,face_texture())

def mesh(name, v, f, material, uv=None, pivot=(0,0,0)):
    data = bpy.data.meshes.new(name)
    data.from_pydata([Vector(p)-Vector(pivot) for p in v],[],f)
    data.update()
    # The lofts deliberately share all ring vertices, including the UV seam.
    if uv:
        layer=data.uv_layers.new()
        for poly in data.polygons:
            coords=[uv[data.loops[i].vertex_index] for i in poly.loop_indices]
            seam_uv=max(a for a,b in coords)-min(a for a,b in coords)>.5
            for i,(a,b) in zip(poly.loop_indices,coords):
                layer.data[i].uv=(a+1 if seam_uv and a<.5 else a,b)
    bm=bmesh.new(); bm.from_mesh(data)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(data); bm.free()
    for p in data.polygons:
        p.use_smooth=True
    ob=bpy.data.objects.new(name,data)
    bpy.context.collection.objects.link(ob); ob.location=pivot
    data.materials.append(material)
    return ob

def loft(name, rings, detail, material, shape=None, pivot=(0,0,0)):
    v=[];uv=[]
    for i,(z,rx,ry,cx,cy) in enumerate(rings):
        for k in range(detail):
            a=k*2*M.pi/detail
            pt=[cx+rx*M.sin(a), cy+ry*M.cos(a),z]
            if shape: pt=shape(pt,a,z,rx,ry)
            v.append(pt);uv.append((k/detail, (z-rings[0][0])/(rings[-1][0]-rings[0][0]) if name=='G01_Face' else i/(len(rings)-1)))
    f=[tuple(reversed(range(detail))),tuple(range(len(v)-detail,len(v)))]
    for i in range(len(rings)-1):
        for k in range(detail):
            j=(k+1)%detail
            f.append((i*detail+k,i*detail+j,(i+1)*detail+j,(i+1)*detail+k))
    return mesh(name,v,f,material,uv,pivot)

def tube(path, radii, n=7):
    v=[]; f=[]
    for i,p in enumerate(path):
        t=(Vector(path[min(i+1,len(path)-1)])-Vector(path[max(i-1,0)])).normalized()
        a=t.cross(Vector((0,1,0)))
        if a.length<.01:a=t.cross(Vector((1,0,0)))
        a.normalize()
        b=t.cross(a).normalized()
        for j in range(n):
            q=j*2*M.pi/n
            v.append(Vector(p)+radii[i]*(M.cos(q)*a+M.sin(q)*b))
    for i in range(len(path)-1):
        for j in range(n):
            f.append((i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j))
    f.extend((tuple(reversed(range(n))),tuple(range(len(v)-n,len(v)))))
    return v,f

def batch(name, tubes, material, pivot=(0,0,0)):
    v=[]; f=[]
    for path,radii,n in tubes:
        vv,ff=tube(path,radii,n)
        f.extend(tuple(len(v)+j for j in p) for p in ff);v.extend(vv)
    return mesh(name,v,f,material,pivot=pivot)

def folds(p,a,z,rx,ry):
    depth=(.009+.016*(1-z))*(.5+.5*M.cos(3*a+.5))
    drift=.009*M.sin(7*a+2*z)+depth*M.sin(11*a+3*z+M.sin(5*a))
    p[0]+=M.sin(a)*drift
    p[1]+=M.cos(a)*drift
    p[2]+=(.019*M.sin(4*a)+.011*M.sin(9*a))*max(0,(.8-z)/.62)
    return p

skirt=[(.115,.158,.132,-.009,.007),(.145,.159,.132,-.009,.007),
       (.20,.163,.129,-.011,.002),(.30,.163,.122,-.010,.001),
       (.43,.154,.109,-.006,0),(.56,.143,.102,-.002,0),
       (.72,.132,.097,0,0),(.87,.120,.101,0,0),
       (.98,.121,.099,0,0),(1.055,.106,.084,0,-.004)]
loft("G01_Wrap",skirt,42,wrap,folds)
loft("G01_Bodice",[(1.023,.109,.085,0,0),(1.10,.106,.080,0,0),
       (1.24,.117,.081,0,0),(1.33,.130,.086,0,0),(1.40,.143,.070,0,0),
       (1.45,.111,.058,0,0),(1.486,.060,.055,0,.005),(1.511,.050,.049,0,.006)],32,bodice,folds)
loft("G01_WaistTie",[(.994,.122,.098,0,0),(1.002,.124,.099,0,0),(1.027,.114,.092,0,0),(1.034,.110,.087,0,0)],42,seam,folds)
edges=[]
for i in range(29):
    a=i*2*M.pi/29 + .01*M.sin(i*2)
    z=.117
    p=folds([-.009+.158*M.sin(a),.007+.132*M.cos(a),z],a,z,.158,.132)
    edges.append(([p,(p[0]+.004*M.sin(i),p[1]+.001,p[2]-(.011+.008*(.5+.5*M.sin(i*1.9))))],[.0014,.00032],5))
batch("G01_HemThreads",edges,seam)
loft("G01_Neck",[(1.407,.057,.047,0,0),(1.49,.039,.040,0,.001),
                (1.55,.044,.043,0,.006),(1.59,.040,.038,0,.005)],28,skin)

def faceform(p,a,z,rx,ry):
    gate=max(0,M.cos(a))**4
    x=p[0]
    def swell(cx,cz,dx,dz,amp):
        return amp*M.exp(-((x-cx)/dx)**2-((z-cz)/dz)**2)
    p[1]+=gate*(swell(-.001,1.632,.014,.027,.017)+swell(-.002,1.608,.014,.010,.018)
               +swell(-.002,1.562,.033,.012,.007)+swell(-.001,1.582,.022,.006,.008)
               +sum(swell(side*.037,1.622,.019,.014,.013)
                   +swell(side*.026,1.648+.002*side,.018,.009,-.017)
                   +swell(side*.030,1.662+.002*side,.023,.006,.009)
                   +swell(side*.011,1.603,.006,.004,-.006)
                   +swell(side*.042,1.597,.011,.014,-.006) for side in (-1,1)))
    return p

fac=[(1.540,.027,.039,0,.005),(1.553,.038,.049,0,.003),
     (1.567,.044,.052,0,.004),(1.58,.049,.052,0,.005),
     (1.592,.054,.056,0,.008),(1.604,.057,.058,0,.003),
     (1.615,.060,.059,0,.001),(1.630,.059,.062,0,0),
     (1.641,.059,.061,0,0),(1.650,.059,.064,0,0),
     (1.661,.060,.064,0,0),(1.675,.060,.062,0,-.001),
     (1.698,.058,.058,0,-.003),(1.730,.050,.048,0,-.006),
     (1.748,.009,.012,0,-.006)]
loft("G01_Face",fac,52,face_skin,faceform)
def facepoint(x,z,offset=.0017):
    i=next(i for i in range(len(fac)-1) if fac[i][0]<=z<=fac[i+1][0])
    u=(z-fac[i][0])/(fac[i+1][0]-fac[i][0])
    rx,ry,cx,cy=[a+u*(b-a) for a,b in zip(fac[i][1:],fac[i+1][1:])]
    a=M.asin(max(-.99,min(.99,(x-cx)/rx)))
    v=faceform([x,cy+ry*M.cos(a),z],a,z,rx,ry)
    v[1]+=offset
    return v

details=[]
for side in (-1,1):
    dz=.0025*side
    upper=[facepoint(side*x,z+dz) for x,z in [(.012,1.644),(.019,1.647),(.029,1.647),(.036,1.645),(.042,1.643)]]
    lower=[facepoint(side*x,z+dz,.0012) for x,z in [(.012,1.644),(.021,1.641),(.031,1.641),(.042,1.643)]]
    details += [(upper,[.0007,.0014,.0016,.0012,.00065],7),(lower,[.00055,.0009,.001,.00055],7)]
    details += [([facepoint(side*.025,1.642+dz,.0020),facepoint(side*.025,1.647+dz,.0021)],[.0028,.0025],9)]
    details += [([facepoint(side*x,z,.0013) for x,z in [(.005,1.603),(.010,1.602),(.015,1.603)]],[.0004,.0011,.00035],6)]
details += [([facepoint(x,z) for x,z in [(-.018,1.582),(-.011,1.581),(-.004,1.580),(.004,1.581),(.014,1.578)]],
             [.00045,.0010,.0015,.0013,.0005],7)]
batch("G01_Eyes_and_Mouth",details,lips)
# Organic cap plus asymmetric grouped locks, rather than a heavy helmet or
# nine identical ropes. Leave the near cheek exposed for the pier shot.
def hairline(p,a,z,rx,ry):
    if z<1.72:
        front=max(0,M.cos(a))
        p[2]+=(1-(z-1.66)/.06)*(-.004*front**3 + .004*M.sin(5*a)+.004*M.sin(9*a))
    p[0]*=1+.016*M.sin(13*a)
    p[1]*=1+.019*M.sin(11*a)
    return p
loft("G01_Crown",[(1.664,.059,.062,0,-.007),(1.698,.066,.067,0,-.003),
     (1.727,.066,.060,0,-.004),(1.749,.058,.049,0,-.007),
     (height-.013,.033,.030,-.004,-.009),(height,.007,.009,-.004,-.009)],36,hair,hairline)
random.seed(721)
wet=[]
for j in range(24):
    a=.64+j*(2*M.pi-1.24)/23+.021*M.sin(j*3.71)
    x=.063*M.sin(a); y=.065*M.cos(a)
    side=1 if x>=0 else -1
    drop=1.04 + .39*(.5+.5*M.sin(7.4*j+.5)) + .030*M.sin(2.4*j)
    wave=.008*M.sin(j*1.61)
    wet.append(([(x*.55,y*.66,1.763),(x,y,1.731),
                (x*1.04+wave,y*1.11,1.654),
                (x*1.28-wave*1.3,y*1.18-.013,1.551),
                (x*1.36+wave,y*1.21-.020+.014*side,1.438),
                (x*1.54+wave*2,y*1.29-.035-.019*side,drop)],
                [.0027,.0059+.001*(j%4),.0092,.0075,.0046,.00035],7))
tails=[(-.035,1.53),(-.016,1.47),(.005,1.63),(.022,1.57),(.046,1.67),(.057,1.60)]
for j,(endx,endz) in enumerate(tails):
    x=-.022+j*.009
    wet.append(([(x,.025,1.770),(x+.003,.050,1.747),(x+.009,.062,1.725),
                 (endx*.72,.082+.004*(j%2),1.681),
                 (endx*.95,.088+.006*(j%3),max(endz+.023,1.643)),
                 (endx,.076+.015*(j%3),endz)],
                [.0014,.0041,.0052,.0053,.003,.00028],7))
h=batch("G01_WetLocks",wet[:24],hair,(0,0,1.70))
fringe=batch("G01_Fringe",wet[24:],locks,(0,0,1.70))
limbs=[]; hands=[]
for s in (-1,1):
    shoulder=[(s*.105,0,1.41),(s*.137,.002,1.35),(s*.151,.015,1.21),
              (s*.152,.034,1.10),(s*.150,.050,1.04)]
    limbs.append((shoulder,[.037,.045,.033,.026,.023],12))
    wrist=(s*.143,.087,.80)
    limbs_skin=[(s*.15,.048,1.047),(s*.151,.057,.99),(s*.149,.076,.90),wrist]
    hands.append((limbs_skin,[.022,.027,.021,.0145],12))
    # Hands share a broad palm; finger bases sit inside it rather than float.
    hands.append(([wrist,(s*.145,.093,.775),(s*.144,.096,.735)],[.0155,.028,.022],12))
    for k in range(4):
        x=s*(.122+.014*k)
        z=.69-.012*(1-abs(k-1.6)/2)
        hands.append(([(x,.097,.750),(x+s*.001,.106,.721),(x,.115,z),
                       (x-s*.002,.118,z-.009)],[.0078,.007,.0054,.0025],8))
    hands.append(([(s*.125,.095,.775),(s*.109,.109,.744),(s*.099,.117,.728)],[.010,.007,.003],8))
batch("G01_Sleeves",limbs,sleeves)
batch("G01_Hands",hands,skin)
# Keep the old feet/ground relationship. Waterlogged fabric hides heel detail.
feet=[]
for s in (-1,1):
    feet.append(([(s*.052,-.029,.21),(s*.052,-.011,.104),
                  (s*.055,.010,.065),(s*.053,.053,.043),(s*.055,.093,.035)],
                 [.023,.028,.029,.031,.016],12))
batch("G01_BareFeet",feet,skin)

# A continuous forward bend, not a whole-model tilt. Soles stay anchored.
# Add an uneven shoulder line and keep neck/cloth/skin together at their joins.
def lean(p):
    t=max(0.0,min(1.0,(p.z-.92)/.61))
    drift=.053*t*t
    return Vector((p.x-.025*t*t,p.y+drift+.051*p.x*t,p.z-.10*p.x*t-.025*t*t))

for ob in bpy.context.scene.objects:
    if not ob.type=="MESH":
        continue
    anchor=ob.location.copy()
    for vert in ob.data.vertices:
        point=vert.co+anchor
        posed=lean(point)
        if ob.name in ("G01_Sleeves","G01_Hands"):
            s=1 if point.x>0 else -1
            lower=max(0.0,min(1.0,(1.14-point.z)/.45))
            if s>0: # one elbow cants out and the loose wrist folds inward
                posed.x+=.065*M.sin(M.pi*lower)-.029*lower*lower
                posed.y+=.094*lower*lower
                posed.z+=.061*lower
            else: # the trailing hand drops behind the near hip
                posed.x-=.011*lower
                posed.y-=.049*lower
            curl=max(0.0,min(1.0,(.743-point.z)/.055))
            posed.y+=s*.020*curl*curl
        if ob.name in ("G01_Wrap","G01_WaistTie","G01_HemThreads"):
            wet_weight=max(0.0,min(1.0,(.92-point.z)/.77))
            posed.x-=.045*wet_weight*wet_weight
            posed.y-=.022*wet_weight+.012*M.sin(4.0*point.z)*wet_weight
            if ob.name=="G01_WaistTie":
                posed.z+=.155*point.x
        vert.co=posed-anchor

head=bpy.data.objects.new("G01_HeadPivot",None)
bpy.context.collection.objects.link(head)
head.location=lean(Vector((0,.004,1.516)))
bpy.context.view_layer.update()
for group in ("G01_Face","G01_Eyes_and_Mouth","G01_Crown","G01_WetLocks","G01_Fringe"):
    ob=bpy.data.objects[group]
    world=ob.matrix_world.copy()
    ob.parent=head
    ob.matrix_world=world

scene=bpy.context.scene
scene.name="Undertow"
scene.render.fps=24
scene.frame_start=1
scene.frame_end=97
# Motion starts almost still, then lifts toward the player late in the loop.
# The wet fringe lags the turn a beat, returning to the same pose at the seam.
poses=[
    (1,(-.164,.136,-.110)),(24,(-.167,.136,-.108)),
    (46,(-.157,.137,-.108)),(57,(-.148,.145,-.098)),
    (66,(.024,.080,.031)),(76,(.018,.075,.021)),
    (89,(-.157,.135,-.108)),(97,(-.164,.136,-.110)),
]
for frame,angle in poses:
    head.rotation_euler=angle
    head.keyframe_insert(data_path="rotation_euler",frame=frame)
for ob,sign,amp in [(h,1,.022),(fringe,-1,.014)]:
    for frame,wave in [(1,0),(26,.15),(50,.24),(69,1),(79,.36),(91,-.38),(97,0)]:
        ob.rotation_euler=(wave*amp*1.40,sign*wave*amp,wave*amp*.65)
        ob.keyframe_insert(data_path="rotation_euler",frame=frame)
scene.frame_set(1)
bpy.ops.export_scene.gltf(filepath=output,export_format='GLB',
                         export_animation_mode='ACTIVE_ACTIONS',
                         export_nla_strips_merged_animation_name='Undertow')
