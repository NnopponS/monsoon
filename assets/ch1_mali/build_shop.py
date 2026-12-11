"""Rebuild the private art candidate, not an archival copy. Python + numpy + Pillow.
Metric local frame: x across facade, +z into shop, floor y=0. Embedded chapter textures.
"""
from pathlib import Path
import struct,json,io,math,random
from collections import defaultdict
import numpy as np
from PIL import Image,ImageDraw,ImageFont,ImageEnhance
D=Path(__file__).resolve().parent; A=D.parent; MAT=A/'models'/'districts'
groups=defaultdict(lambda:defaultdict(lambda:[[],[],[],[]])); group='Shell'
rng=random.Random(2547)
def face(mat,pts,uv=None):
    pts=np.array(pts,float); n=np.cross(pts[1]-pts[0],pts[2]-pts[0]); n/=np.linalg.norm(n)
    L=np.linalg.norm(pts[1]-pts[0]); H=np.linalg.norm(pts[-1]-pts[0])
    if uv is None:
        # Teak/paint grain runs vertically in image. Align long axis and vary each board cut.
        a,b=rng.random(),rng.random()
        if L>H: uv=[(a,b),(a,b+L/2.1),(a+H/.88,b+L/2.1),(a+H/.88,b)]
        else: uv=[(a,b),(a+L/.88,b),(a+L/.88,b+H/2.1),(a,b+H/2.1)]
    p,nn,uvs,idx=groups[group][mat]; i=len(p)
    p.extend(pts.tolist());nn.extend([n.tolist()]*len(pts));uvs.extend(uv[:len(pts)])
    idx.extend([i,i+1,i+2]); 
    if len(pts)==4: idx.extend([i,i+2,i+3])
def box(x,y,z,w,h,d,mat,rx=0,rz=0):
    ax,az=math.radians(rx),math.radians(rz)
    pts=[]
    for a,b,c in [(-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)]:
        a,b,c=a*w/2,b*h/2,c*d/2
        b,c=b*math.cos(ax)-c*math.sin(ax),b*math.sin(ax)+c*math.cos(ax)
        a,b=a*math.cos(az)-b*math.sin(az),a*math.sin(az)+b*math.cos(az)
        pts.append((x+a,y+b,z+c))
    for f in [(1,0,3,2),(4,5,6,7),(0,4,7,3),(5,1,2,6),(3,7,6,2),(4,0,1,5)]: face(mat,[pts[i] for i in f])
def vessel(x,y,z,rings,mat,n=12):
    for (h0,r0),(h1,r1) in zip(rings,rings[1:]):
        for k in range(n):
            t1,t0=math.tau*(k+1)/n,math.tau*k/n
            def pt(h,r,t):return (x+r*math.cos(t),y+h,z+r*math.sin(t))
            face(mat,[pt(h0,r0,t1),pt(h0,r0,t0),pt(h1,r1,t0),pt(h1,r1,t1)])
    h,r=rings[-1]
    for i in range(n):face(mat,[(x,y+h,z),pt(h,r,math.tau*(i+1)/n),pt(h,r,math.tau*i/n)])
def plankrun(lo,hi,y,z,h,d,mat='teak',count=1):
    for i in range(count):
        w=(hi-lo)/count
        box(lo+w*(i+.5),y,z,w-.003,h,d,mat)
def fixture(x,y,z):
    box(x,y,z,1.00,.068,.15,'dark')
    box(x,y-.048,z,.85,.043,.065,'lamp')
    for k in [-.447,.447]:box(x+k,y-.036,z,.046,.063,.088,'enamel')
# Open-sided forecourt is on the level market crossing; own supported footing from rope to threshold.
group='Floors_and_supports'
for side in [-1,1]:
    for v in [.11,2.74,5.52,8.45]:
        box(side*2.61,2.87,v,.17,5.90,.18,'darkwood')
        box(side*2.61,.10,v,.255,.28,.25,'cement')
for i in range(23):
    x=-2.70+(i+.5)*5.4/23
    box(x,-.048,4.3,5.4/23-.003,.096,8.60,'wornwood')
for x in [-2.53,-1.34,0,1.25,2.53]:box(x,-.25,4.3,.16,.32,8.60,'darkwood')
for v in [.08,2.6,5.4,8.5]:box(0,-.46,v,5.42,.20,.21,'darkwood')
for i in range(18):
    x=-2.70+(i+.5)*3.80/18
    box(x,2.91,4.3,3.80/18-.004,.10,8.60,'wornwood')
for v,length in [(1.02,2.04),(7.80,1.60)]:
    for i in range(8):
        box(1.10+(i+.5)*.20,2.91,v,.196,.10,length,'wornwood')
for v in [.21,1.88,3.6,5.28,6.98,8.41]:
    L=5.38 if v<2 or v>6.99 else 3.8
    box(-2.69+L/2,2.775,v,L,.17,.12,'darkwood')
for x in [-2.52,-1.33,-.12,.99]:box(x,2.742,4.30,.105,.17,8.55,'darkwood')
# Ventilated weatherboard side walls; real seams, misaligned butt joints and belt trim.
group='Teak_weatherboards'
for side in [-1,1]:
    for i in range(27):
        cy=.14+i*.212
        split=[3.80,5.15,2.77,6.05][(i+(side==1))%4]
        for a,b in [(0,split),(split,8.6)]:box(side*2.668,cy,(a+b)/2,.085,.210,b-a-.008,'teak' if i%5 else 'pale')
    for h in [.18,2.88,5.79]:box(side*2.70,h,4.3,.082,.118,8.66,'darkwood')
for z in [8.58]:
    for i in range(27):box(0,.14+i*.212,z,5.4,.210,.09,'teak' if i%6 else 'pale')
# Front: 2 m opening + folding timber shutters and a side service window.
group='Facade_and_folding_shutters'
for a,b in [(-2.7,-1.17),(.92,2.7)]:
    for i in range(12): box((a+b)/2,.133+i*.208,-.012,b-a,.201,.11,'teak' if i%4 else 'pale')
for x in [-1.13,.89]:box(x,1.26,-.045,.12,2.52,.16,'darkwood')
for x in [-1.03,-.96,.78]:box(x,1.14,.10,.058,2.25,.28,'teal')
for x in [-1.03,-.96,.78]:
    for h in [.26,1.95]:box(x,h,-.05,.069,.12,.03,'metal')
box(0,2.64,0,5.42,.33,.17,'darkwood')
for a,b in [(-2.67,-2.23),(-.59,.50),(2.14,2.67)]:
    for i in range(13):box((a+b)/2,3.04+i*.209,0,b-a,.202,.1,'teak' if i%4 else 'pale')
for x in [-1.41,1.32]:
    for i in range(4):
        box(x,3.07+i*.20,0,1.66,.192,.103,'teak')
        box(x,5.20+i*.197,0,1.66,.19,.103,'teak')
    for s in [-1,1]:
        cx=x+s*.40
        for dx in [-.37,.37]:box(cx+dx,4.50,-.036,.047,1.17,.089,'teal')
        for h in [3.94,5.06]:box(cx,h,-.038,.78,.073,.085,'teal')
        for i in range(9):box(cx,4.01+i*.12,-.04,.689,.105,.065,'teal',rx=-26)
    box(x,3.88,-.078,1.83,.082,.23,'darkwood')
for h in [.13,2.92,5.76]: 
    if h>.2:box(0,h,-.05,5.56,.13,.16,'darkwood')
# Upper gables clad in narrow tapered lengths, ridge runs front to back.
group='Galvanized_roof_and_gable'
for z in [-.015,8.60]:
    # Continuous recessed triangular liner closes the slivers between the clipped board ends.
    prof=[(-2.75,5.78,z), (0,7.34,z), (2.75,5.78,z)]
    face('darkwood',prof if z<0 else prof[::-1])
    for j in range(7):
        y=5.87+j*.205
        w=5.4*(1-(y-5.82)/1.49)
        if w>.18:box(0,y,z,w,.196,.10,'teak' if j%3 else 'pale')
for s in [-1,1]:
    theta=math.radians(27);half=3.09; dx=half/2; y=7.34-dx*math.tan(theta)
    box(s*dx,y,4.28,half/math.cos(theta),.085,9.42,'zinc',rz=-s*27)
    for j in range(31):
        v=-.40+j*.31
        box(s*dx,y+.053,v,half/math.cos(theta),.040,.034,'zinc_edge',rz=-s*27)
    for v in [-.45,8.99]:box(s*dx,y-.05,v,half/math.cos(theta),.17,.095,'teak',rz=-s*27)
box(0,7.36,4.28,.16,.11,9.48,'zinc_edge')
# Small galvanized rain canopy braced into the frame, fascia at street reading height.
group='Canopy_and_shop_sign'
box(0,2.73,-.88,5.58,.062,1.91,'zinc',rx=-10)
for j in range(32):box(-2.70+j*.174,2.766,-.88,.032,.032,1.91,'zinc_edge',rx=-10)
for x in [-2.48,0,2.48]:
    box(x,2.67,-.88,.087,.10,1.92,'darkwood',rx=-10)
    if x:box(x,2.31,-.62,.092,.092,1.38,'teak',rx=-29)
box(0,2.54,-1.81,5.60,.095,.095,'darkwood')
box(0,2.82,-1.765,3.56,.43,.082,'darkwood')
face('sign',[(1.72,2.63,-1.810),(-1.72,2.63,-1.810),(-1.72,3.01,-1.810),(1.72,3.01,-1.810)],[(1,1),(0,1),(0,0),(1,0)])
# Correct reading direction from the street (-Z, viewer's right = -X).
groups[group]['sign'][2][:]=[(0,1),(1,1),(1,0),(0,0)]
# Old wood sales counter, jointed fascia, dark toe, brass pulls, inset counter-top and ledger.
group='Counter_and_ledger'
box(-.80,.48,3.39,2.61,.86,.68,'teak');box(-.80,.915,3.39,2.78,.11,.78,'wornwood')
box(-.80,.9685,3.39,2.72,.008,.747,'countertop')
box(-.80,.105,3.036,2.64,.15,.06,'darkwood')
for i in range(11):box(-2.03+i*.246,.48,3.034,.235,.64,.047,'teak' if i%3 else 'pale')
for x in [-1.98,-.79,.38]:box(x,.47,3.0,.052,.70,.052,'darkwood')
for h in [.18,.79]:box(-.80,h,3.0,2.65,.058,.055,'darkwood')
# Ledger has open pale pages, a central cloth binding, no text or fabricated evidence.
box(.05,.985,3.22,.39,.028,.267,'bookcloth')
for s in [-1,1]:box(.05+s*.094,1.001,3.22,.182,.013,.25,'paper',rz=s*2)
box(.05,1.007,3.22,.006,.009,.25,'binding')
# Mechanical grocery scale: enamel foot, physical calibrated circular dial, red pointer and dished pan.
sx,sy,sz=-1.86,.973,3.37
box(sx,sy+.04,sz,.36,.08,.30,'tinblue')
box(sx,sy+.16,sz,.26,.22,.19,'tinblue')
for j in range(24):
    t0=math.tau*j/24;t1=math.tau*(j+1)/24
    face('cream',[(sx,sy+.165,sz-.101),(sx+.105*math.cos(t1),sy+.165+.105*math.sin(t1),sz-.101),(sx+.105*math.cos(t0),sy+.165+.105*math.sin(t0),sz-.101)])
for j in range(11):
    t=j*math.pi/10
    box(sx+.087*math.cos(t),sy+.165+.087*math.sin(t),sz-.103,.014,.006,.003,'dark',rz=math.degrees(t))
box(sx-.017,sy+.186,sz-.108,.009,.065,.005,'clay',rz=35)
vessel(sx,sy+.27,sz,[(0,.044),(.033,.048),(.065,.158),(.083,.178)],'metal',20)
# Stock with repeated recognizable shapes: amber bottles, tin rows, porcelain jars, twine-wrapped cartons.
group='Grocery_stock'
for z in [5.13,7.40]:
    for v in [z-.85,z+.85]:
        for x in [-2.49,-2.06]:box(x,1.20,v,.068,2.4,.069,'darkwood')
    for h in [.19,.73,1.27,1.81,2.36]:
        box(-2.27,h,z,.53,.063,1.83,'wornwood')
        box(-2.005,h,z,.030,.090,1.83,'pale')
    for row,h in enumerate([.223,.763,1.303,1.843]):
        for i in range(6):
            v=z-.66+i*.26
            if row==3 and i%4==1:continue
            if row==0:
                box(-2.25,h+.15,v,.34,.30,.24,'cardboard')
                box(-2.074,h+.15,v,.008,.30,.025,'binding')
            elif row==1:
                vessel(-2.21,h,v,[(0,.087),(.013,.098),(.23,.098),(.24,.09)],'ceramic')
                vessel(-2.21,h+.24,v,[(0,.089),(.038,.089)],'metal')
            elif row==2:
                vessel(-2.20,h,v,[(0,.071),(.16,.071),(.20,.038),(.28,.032)],'amber')
                vessel(-2.20,h+.28,v,[(0,.034),(.023,.034)],'cream')
                vessel(-2.20,h+.048,v,[(0,.072),(.091,.072)],'paper')
            else:
                box(-2.23,h+.112,v,.20,.224,.181,['tinblue','cream','clay'][i%3])
                box(-2.128,h+.105,v,.007,.048,.176,'paper')
# Small work stock behind counter, upper floor furnished away from landing.
group='Domestic_details'
for x in [-1.55,-.64,.28]:box(x,.63,7.96,.104,1.18,.10,'darkwood')
box(-.64,1.21,8.0,2.09,.093,.78,'wornwood')
for i in range(4):
    x=-1.36+i*.27
    vessel(x,1.256,8.,[(0,.085),(.04,.105),(.18,.105),(.235,.07)],'ceramic' if i%2 else 'tinblue')
box(-1.19,3.20,6.57,1.42,.18,2.34,'teak')
for x in [-1.82,-.55]:
    for z in [5.52,7.61]:box(x,3.065,z,.12,.21,.12,'darkwood')
box(-1.19,3.31,6.56,1.35,.042,2.24,'reed')
for i in range(35):box(-1.19,3.336,5.49+i*.062,1.34,.012,.015,'binding' if i%6==0 else 'reed')
box(-1.19,3.38,7.27,.83,.105,.34,'cream')
for j in range(2):
    box(-1.70,3.19+j*.39,1.22,.93,.38,.61,'teak')
    box(-1.70,3.19+j*.39,.907,.12,.055,.02,'metal')
fixture(-.38,2.72,2.86);fixture(-.64,5.64,6.60)
# 17 visible treads. Runtime collider is a single smooth inclined deck for the stock FPS capsule.
group='Stairs_and_banisters'
run=4.8;rise=2.96;ang=math.degrees(math.atan2(rise,run))
for i in range(17):
    f=(i+.5)/17
    box(1.88, f*rise-.042,2.20+f*run,1.42,.086,run/17+.026,'wornwood')
for x in [1.23,2.52]:
    box(x,1.48-.12,4.60,.088,.16,math.hypot(rise,run),'darkwood',rx=-ang)
    box(x,1.48+.88,4.60,.063,.081,math.hypot(rise,run),'teak',rx=-ang)
    for i in range(8):
        f=i/7;box(x,f*rise+.43,2.2+f*run,.052,.91,.052,'teak')
for i in range(10):
    f=i/9;box(1.07,3.435,2.12+4.78*f,.063,.95,.063,'teak')
box(1.07,3.90,4.51,.081,.080,4.85,'wornwood')
box(1.07,3.37,4.51,.040,.053,4.85,'teak')
for x in [1.11,1.82,2.50]:box(x,3.435,2.06,.062,.95,.064,'teak')
box(1.85,3.90,2.06,1.53,.08,.08,'wornwood')
# Build glTF from deterministic indexed faces. Local texture files are reused as genuine source.
blob=bytearray(); views=[];acc=[];materials=[];images=[];textures=[];meshes=[];nodes=[]
def view(data,target=None):
    while len(blob)%4:blob.append(0)
    i=len(views); d={'buffer':0,'byteOffset':len(blob),'byteLength':len(data)}
    if target:d['target']=target
    views.append(d);blob.extend(data);return i
def accessor(vals,typ,tag):
    a=np.array(vals, dtype='<u4' if typ=='SCALAR' else '<f4'); d={'bufferView':view(a.tobytes(),tag),'componentType':5125 if typ=='SCALAR' else 5126,'count':len(a),'type':typ}
    d.update(min=np.atleast_1d(a.min(axis=0)).tolist(),max=np.atleast_1d(a.max(axis=0)).tolist())
    acc.append(d);return len(acc)-1
def tex(data,name):
    images.append({'name':name,'mimeType':'image/jpeg','bufferView':view(data)});textures.append({'source':len(images)-1,'sampler':0});return len(textures)-1
# Restrain saturated grass-gold grain indoors; source scans and their wood structure are retained.
from PIL import ImageFilter
board=Image.open(MAT/'landing_booth_wharf_ironwood.jpg').convert('RGB')
board=ImageEnhance.Color(board).enhance(.54)
board=Image.blend(board,board.filter(ImageFilter.GaussianBlur(9)),.32)
board=ImageEnhance.Contrast(board).enhance(.79)
raw=io.BytesIO();board.save(raw,'JPEG',quality=90)
wood=tex(raw.getvalue(),'Mali_ironwood')
teal=tex((MAT/'market_walk_shop_timber_teal.jpg').read_bytes(),'Mali_teal')
zinc=tex((MAT/'market_walk_awning_zinc.jpg').read_bytes(),'Mali_zinc')
sign=Image.open(MAT/'market_walk_shop_timber_teal.jpg').convert('RGB').resize((1400,170));sign=ImageEnhance.Brightness(sign).enhance(.60)
p=ImageDraw.Draw(sign);p.rounded_rectangle((8,8,1392,162),radius=9,outline=(186,166,120),width=3)
f=ImageFont.truetype(str(A/'fonts'/'Waree.ttf'),105);p.text((700,81),'ร้านชำป้ามะลิ',font=f,anchor='mm',fill=(240,221,178))
out=io.BytesIO();sign.save(out,'JPEG',quality=92);sgn=tex(out.getvalue(),'Mali_handlettered_sign')
props={'countertop':([.35,.47,.40],teal),'teak':([.82,.76,.70],wood),'pale':([.98,.89,.78],wood),'darkwood':([.40,.37,.34],wood),'wornwood':([.78,.76,.73],wood),'teal':([.87,.96,.92],teal),'zinc':([.79,.82,.82],zinc),'zinc_edge':([.39,.43,.43],None),'cement':([.35,.32,.27],None),'sign':([1,1,1],sgn),'dark':([.062,.070,.065],None),'enamel':([.7,.7,.56],None),'lamp':([.89,.87,.64],None),'metal':([.40,.36,.21],None),'paper':([.84,.75,.56],None),'bookcloth':([.098,.17,.13],None),'binding':([.4,.27,.14],None),'cardboard':([.47,.31,.16],None),'ceramic':([.57,.61,.50],None),'cream':([.69,.66,.5],None),'amber':([.22,.12,.047],None),'tinblue':([.158,.31,.32],None),'clay':([.55,.26,.16],None),'reed':([.54,.41,.22],None)}
for k,(color,t) in props.items():
    m={'name':k,'pbrMetallicRoughness':{'baseColorFactor':color+[1], 'metallicFactor':.28 if k in ['metal','zinc','zinc_edge'] else 0,'roughnessFactor':.48 if k in ['zinc','ceramic','amber','metal'] else .86}}
    if t is not None:m['pbrMetallicRoughness']['baseColorTexture']={'index':t}
    if k=='lamp':m['emissiveFactor']=[.68,.55,.36]
    materials.append(m)
for name,mats in groups.items():
    prim=[]
    for m,(p,n,u,idx) in mats.items():
        prim.append({'attributes':{'POSITION':accessor(p,'VEC3',34962),'NORMAL':accessor(n,'VEC3',34962),'TEXCOORD_0':accessor(u,'VEC2',34962)},'indices':accessor(idx,'SCALAR',34963),'material':list(props).index(m)})
    nodes.append({'name':name,'mesh':len(meshes)});meshes.append({'name':name,'primitives':prim})
while len(blob)%4:blob.append(0)
g={'asset':{'version':'2.0','generator':'MONSOON private chapter / deterministic Mali grocery rebuild'},'scene':0,'scenes':[{'nodes':list(range(len(nodes)))}],'nodes':nodes,'meshes':meshes,'buffers':[{'byteLength':len(blob)}],'bufferViews':views,'accessors':acc,'materials':materials,'textures':textures,'images':images,'samplers':[{'wrapS':10497,'wrapT':10497}]}
j=json.dumps(g,separators=(',',':')).encode();j+=b' '*(-len(j)%4)
(D/'mali_house.glb').write_bytes(b'glTF'+struct.pack('<II',2,28+len(j)+len(blob))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(blob),b'BIN\0')+blob)
print('Metric Mali house:',len(nodes),'parts,',sum(len(v[3])//3 for m in groups.values() for v in m.values()),'triangles.')
