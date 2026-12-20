import bpy, json, struct
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import numpy as np

ROOT=Path(__file__).resolve().parent
SOURCES=ROOT.parents[1]/'assets'
CAST=sorted((SOURCES/'models/characters').glob('*.glb'))
HANDS=[SOURCES/f for f in ['ch1_player_hands/recorder_grips.glb','ch1_gate/ton_latch_hand.glb','models/weapons/fp_hands.glb']]
for folder in ['masters','exports','work']:
    (ROOT/folder).mkdir(exist_ok=True)

def load(p):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(p))
    for a in bpy.data.armatures: a.pose_position='REST'
    bpy.context.view_layer.update()
    return [o for o in bpy.data.objects if o.type=='MESH']

def render(name,target,offset,scale,size=480):
    scene=bpy.context.scene
    scene.render.engine='CYCLES'
    scene.cycles.device='CPU'
    scene.cycles.samples=2
    scene.cycles.use_denoising=True
    scene.world=bpy.data.worlds.new('Grey')
    scene.world.color=(.17,.18,.18)
    scene.view_settings.view_transform='AgX'
    scene.view_settings.look='AgX - Medium High Contrast'
    scene.render.resolution_x=scene.render.resolution_y=size
    scene.render.resolution_percentage=100
    bpy.ops.object.camera_add(location=Vector(target)+Vector(offset))
    c=scene.camera=bpy.context.object
    c.rotation_euler=(-Vector(offset)).to_track_quat('-Z','Y').to_euler()
    c.data.type='ORTHO';c.data.ortho_scale=scale
    for vec,power,color in [((2,3,4),550,(1,.88,.77)),((-3,2,1),240,(.7,.88,1)),((0,-3,3),650,(1,.91,.76))]:
        bpy.ops.object.light_add(type='AREA',location=Vector(target)+Vector(vec))
        light=bpy.context.object
        light.rotation_euler=(-Vector(vec)).to_track_quat('-Z','Y').to_euler()
        light.data.energy=power;light.data.color=color;light.data.size=3
    scene.render.filepath=str(ROOT/'work'/f'{name}.png')
    bpy.ops.render.render(write_still=True)
    for ob in list(scene.objects):
        if ob.type in {'LIGHT','CAMERA'}: bpy.data.objects.remove(ob,do_unlink=True)

# Keep the source hierarchy, animation samplers, embedded images and bind matrices
# verbatim. Author in glTF metres (+Y up, -Z forward) against Blender's BVH.
TYPES={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}
class Model:
    def __init__(self,p):
        b=p.read_bytes()
        end=20+int.from_bytes(b[12:16],'little')
        self.d=json.loads(b[20:end]); self.bin=bytearray(b[end+8:])
        self.nodes={n['name']:self.d['meshes'][n['mesh']] for n in self.d['nodes'] if 'mesh' in n}
        self.mat=len(self.d['materials'])
        self.d['materials'].append({'name':'Paint | cotton and skin','doubleSided':True,
            'pbrMetallicRoughness':{'metallicFactor':0,'roughnessFactor':.83}})

    def read(self,i):
        a=self.d['accessors'][i];v=self.d['bufferViews'][a['bufferView']]
        width=['','SCALAR','VEC2','VEC3','VEC4'].index(a['type'])
        return np.frombuffer(self.bin,TYPES[a['componentType']],count=a['count']*width,
            offset=v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,width).copy()

    def add(self,values,kind=5126):
        a=np.array(values,dtype=TYPES[kind]);a=a.reshape(len(a),-1)
        assert np.isfinite(a).all()
        self.bin+=bytes(-len(self.bin)%4)
        self.d['bufferViews'].append(dict(buffer=0,byteOffset=len(self.bin),byteLength=a.nbytes))
        self.bin+=a.tobytes()
        self.d['accessors'].append(dict(bufferView=len(self.d['bufferViews'])-1,
            componentType=kind,count=len(a),type=['','SCALAR','VEC2','VEC3','VEC4'][a.shape[1]],
            min=a.min(0).tolist(),max=a.max(0).tolist()))
        return len(self.d['accessors'])-1

    def save(self,out):
        self.bin+=bytes(-len(self.bin)%4)
        self.d['buffers'][0]['byteLength']=len(self.bin)
        raw=json.dumps(self.d,separators=(',',':')).encode();raw+=b' '*(-len(raw)%4)
        out.write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(raw)+len(self.bin),len(raw),b'JSON')+
            raw+struct.pack('<I4s',len(self.bin),b'BIN\0')+self.bin)

def rgb(hexcode):
    return (np.array(list(bytes.fromhex(hexcode)))/255.)**2.2

class Tailor:
    def __init__(self,m,attr=None,indices=None):
        self.m=m
        self.clear()
        if attr is None: return
        self.v=m.read(attr['POSITION']);self.j=m.read(attr['JOINTS_0']);self.w=m.read(attr['WEIGHTS_0'])
        self.faces=m.read(indices).reshape(-1,3)
        self.tree=BVHTree.FromPolygons(self.v.tolist(),self.faces.tolist(),all_triangles=True)

    def clear(self):
        self.xyz=[];self.colors=[];self.tris=[];self.weights=[];self.joints=[];self.uv=[]

    def grid(self,cols,rows,sample):
        start=len(self.xyz)
        for row in range(rows+1):
            for col in range(cols+1):
                u=col/cols;v=row/rows
                x,y,lift,color=sample(u,v)
                hit,_,idx,_=self.tree.ray_cast((x,y,-.5),(0,0,1))
                if hit is None: raise ValueError(f'outside silhouette {x},{y}')
                tri=self.faces[idx]; a,b,c=self.v[tri,:2]
                r,s=np.linalg.solve(np.stack((b-a,c-a),axis=1),np.array([x,y])-a)
                blend={}
                for i,f in zip(tri,[1-r-s,r,s]):
                    for j,w in zip(self.j[i],self.w[i]): blend[j]=blend.get(j,0)+max(f,0)*w
                joints=sorted(blend,key=blend.get,reverse=True)[:4]
                weights=[blend[j] for j in joints]+[0]*(4-len(joints))
                self.weights.append(np.array(weights)/sum(weights));self.joints.append(joints+[0]*(4-len(joints)))
                self.xyz.append((x,y,hit.z-lift));self.colors.append(np.clip(color,0,1));self.uv.append((u,v))
                if row and col:
                    d=start+row*(cols+1)+col;a=d-cols-2
                    for face in [(a,d-1,d),(a,d,a+1)]:
                        i,j,k=[self.xyz[q] for q in face]
                        self.tris.append(face if (j[0]-i[0])*(k[1]-i[1])<(j[1]-i[1])*(k[0]-i[0]) else face[::-1])

    def sew(self,mesh,replace=True):
        m=self.m
        cloth=bpy.data.meshes.new('Cut and baste')
        cloth.from_pydata(self.xyz,[],self.tris);cloth.update()
        normals=[v.normal[:] for v in cloth.vertices]
        bpy.data.meshes.remove(cloth)
        prim=dict(attributes=dict(POSITION=m.add(self.xyz),NORMAL=m.add(normals),COLOR_0=m.add(self.colors),
            TEXCOORD_0=m.add(self.uv),JOINTS_0=m.add(self.joints,5123),WEIGHTS_0=m.add(self.weights)),
            material=m.mat,indices=m.add(np.ravel(self.tris),5123))
        if replace: mesh['primitives']=[prim]
        else: mesh['primitives'].append(prim)
        self.clear()

# Measured centre, pupil line, half eye span, neckline, waist, lapel dye, binding, depth.
CUTS={
 'mali':(.026,1.494,.037,1.348,.943,'783c32','e1bb80',.090),
 'party_aom':(.007,1.625,.036,1.451,1.057,'454d30','d9ce96',.080),
 'party_ek':(-.009,1.694,.042,1.509,1.099,'23504b','dea34e',.106),
 'party_khim':(.007,1.587,.034,1.414,1.032,'533447','d59e88',.116),
 'player':(-.014,1.670,.040,1.491,1.08,'1e4246','cfaf73',.094),
 'villager_a':(-.014,1.57,.040,1.402,1.01,'54372d','d88745',.082),
 'villager_b':(-.012,1.768,.034,1.575,1.142,'374051','c8b087',.112),
 'villager_c':(-.014,1.505,.04,1.342,.971,'703a32','d6a453',.079)}
from math import sin,cos,pi

def dress(m,name,refit=False):
    cx,eye,span,neck,waist,dye,trim,length=CUTS[name]
    base=rgb(dye);edge=rgb(trim)
    if name!="mali": eye-=.005
    body=m.d['meshes'][0];prim=body['primitives'][0];attr=prim['attributes']
    points=m.read(attr['POSITION']);x,y,z=points.T
    color=m.read(attr['COLOR_0']) if 'COLOR_0' in attr else np.ones_like(points)
    # Cheekbone wedge, orbital recess and warm flush at the wrist.
    def spot(dx,dy,w,h):return np.exp(-((abs(x-cx)-dx)/w)**2-((y-eye-dy)/h)**2)
    front=(z<np.median(z[y>eye]))
    cheek=spot(span+.013,-.030,.025,.017)*front
    orbit=spot(span,.002,.020,.009)*front
    z+=.0016*orbit-.0039*cheek
    color[:,:3]*=1-cheek[:,None]*[.015,.19,.21]-orbit[:,None]*[.21,.29,.26]
    # Deepen the sleeve crease at each wrist; warm the knuckle plane.
    joints=m.read(attr['JOINTS_0'])[:,0]
    for key in ['wrist_L','wrist_R']:
        bone=[m.d['nodes'][i]['name'] for i in m.d['skins'][0]['joints']].index(key)
        hand=joints==bone
        if hand.any():
            t=(y[hand]-y[hand].min())/max(.001,np.ptp(y[hand]))
            color[hand,:3]*=1-np.exp(-((t-.47)/.13)**2)[:,None]*[.05,.19,.23]
    attr['POSITION']=m.add(points);attr['COLOR_0']=m.add(color)
    if name=='mali':
        a=body['primitives'][1]['attributes']
        v=m.read(a['POSITION']);n=m.read(a['NORMAL'])
        c=m.read(a['COLOR_0']) if 'COLOR_0' in a else np.ones_like(v)
        pads=np.exp(-((v[:,1]-.824)/.013)**2)*np.maximum(0,n[:,0]*np.sign(v[:,0]))
        c[:,:3]*=1-pads[:,None]*[.04,.23,.26]
        a['COLOR_0']=m.add(c);a['POSITION']=m.add(v+n*(pads[:,None]*.0008))
    t=Tailor(m,attr,prim['indices'])
    for sign in [-1,1]:
        def lid(u,v):
            f=sin(pi*u);dx=(u-.5)*.040
            return (cx+sign*(span+dx),eye-.001+.005*f+.001*u+(.001+.005*f)*v,
                .0007+.0023*f*sin(pi*v),rgb('482c25' if v==0 else '885039')*(.65+.43*f))
        t.grid(10,3,lid)
        def bag(u,v):
            return (cx+sign*(span+(u-.5)*.035),eye-.004-.005*sin(pi*u)-.002*v,
                .00065+.0008*sin(pi*u),rgb('804a36' if v==0 else 'aa7456'))
        t.grid(9,1,bag)
    t.sew(body,False)
    # Elbow roll: locate the sleeve break between dominant upper and lower arm weights.
    bones=[m.d['nodes'][i]['name'] for i in m.d['skins'][0]['joints']]
    for side in ['L','R']:
        arm=bones.index('arm_'+side);elbow=bones.index('elbow_'+side)
        line=(y[joints==arm].min()+y[joints==elbow].max())*.5+.033
        band=points[((joints==arm)|(joints==elbow))&(abs(y-line)<.073)]
        origin=(band.max(0)+band.min(0))*.5
        radii=(band.max(0)-band.min(0))*(.504 if name in ("party_aom","villager_a") else .455)
        for row,scale in enumerate([.74,.97,1.04,1.02,1.1,1.09,.93]):
            if refit and name=="mali":
                scale *= [1,1.04,1.06,1.10,1.15,1.16,1.10][row]
            f=row/6
            for col in range(17):
                a=2*pi*col/16
                t.xyz.append((origin[0]+radii[0]*scale*cos(a)+((.5-f)*.040*(1 if side=="R" else -1) if name in ("villager_a","party_ek") else 0),line+(f-.5)*.075+.006*cos(a+.6),
                              origin[2]+radii[2]*scale*sin(a)))
                t.colors.append((edge if row==2 else base)*[.46,.63,.94,.75,1.24,1,.5][row]);t.uv.append((col/16,f))
                t.joints.append([arm,elbow,0,0]);t.weights.append([f,1-f,0,0])
                if row and col:
                    k=row*17+col
                    t.tris.extend([(k-18,k-1,k),(k-18,k,k-17)])
        t.sew(m.nodes['d_cuff_'+side])
    # Raised covered placket with a turned edge.
    lower=1.193 if name=="mali" else waist
    t.grid(5,20,lambda u,v:(cx+(u-.5)*.027+.004*sin(v*4),lower+v*(neck-lower-.055),
        .009+.001*sin(pi*u),base*(.62+.54*sin(pi*u))))
    for side in [-1,1]:
        def lapel(u,v):
            x=.002+.100*u
            top=neck-.005-.024*u
            depth=length*(.46+.56*(1-abs(u-.53)*1.95))
            y=top-v*depth
            shade=.69+.45*sin(pi*u)+.19*cos(pi*v)
            return (cx+side*(x+v*(.021*u-.001)),y,.010+.007*sin(pi*u)+.002*v,
                (edge if v==1 else base)*shade)
        t.grid(12,9,lapel)
    t.sew(m.nodes['d_placket'])
    for i in range(3):
        def button(u,v):
            a=2*pi*u;r=.007*(.06+.94*v)
            if i and name=="mali":
                return (cx+(-.081 if i==1 else .081)+r*cos(a),1.183+r*sin(a),.025-.003*v*v,edge*(1.1-.5*v))
            return (cx+.003+r*cos(a),neck-length-.035-i*.076+r*sin(a),.014-.003*v*v,
                    edge*(.45 if v==1 else 1.15-.37*v))
        t.grid(10,3,button);t.sew(m.nodes[f'd_btn{i}'])
    # Front pocket: biased corners, double turnover and a reinforced tab.
    px=cx+(.094 if name!='mali' else -.065);py=waist+.165
    if name=='mali':
        def apron(u,v):
            fold=sin(19*u+1.3*v)+.4*sin(35*u-v)
            return (cx*v+(u-.5)*(.221-.041*v),.61+v*.58+.010*sin(5*u)*(1-v),
                .020+.004*fold,rgb('29544e')*(.89+.25*fold+.17*v) if v>.05 else rgb('193833'))
        t.grid(30,24,apron)
        for side in [-1,1]:
            t.grid(4,15,lambda u,v:(cx+side*(.079+.031*v+.018*(u-.5)),1.173+.14*v,
                .021+.003*sin(pi*u),rgb('dac69a')*(.6+.4*sin(pi*u))))
        py=1.079;px=cx-.025
    def pocket(u,v):
        w=.077-.018*max(0,1-v*4)
        return (px+w*(u-.5),py+.075*v-.005*u,(.029 if name=="mali" else .009)+.005*sin(pi*u)+.003*(v>=.8),
                (edge if v==.9 or (u==.8 and v>=.7) else base)*(.7+.38*sin(pi*u)+.13*v))
    t.grid(10,10,pocket);t.sew(m.nodes['d_pocket'])
    if 'd_sash' in m.nodes:
        side=-1 if name!='villager_b' else 1
        fit=.82 if name=="villager_b" else 1
        def sash(u,v):
            weave=edge if round(12*u) in (1,3,10) else base
            return (cx+side*((v-.52)*.165+(u-.5)*.052)*fit,waist+v*(neck-waist-.064),
                .023+.005*sin(2*pi*u),weave*(.76+.25*sin(pi*u)+.13*sin(v*44)))
        t.grid(12,22,sash);t.sew(m.nodes['d_sash'])
        t.grid(8,13,lambda u,v:(cx+side*(-.084+(u-.5)*.046+.034*v)*fit,waist+.015-.187*v+.018*u,
            .021+.009*sin(u*8+v), (edge if v>.86 else base)*(.83+.26*sin(8*u+v))))
        t.sew(m.nodes['d_sash_tail'])


def build(p):
    name=p.stem
    print('BUILD',name,flush=True)
    m=Model(p)
    if p in CAST: dress(m,name)
    else: hands(m,name)
    out=ROOT/'exports'/p.name
    m.save(out)
    check=Model(out)
    original=Model(p)
    for key in ('nodes','skins','animations','images'):
        assert check.d.get(key)==original.d.get(key)
    assert check.bin.startswith(original.bin)
    tris=sum(check.d['accessors'][r['indices']]['count']//3 for mesh in check.d['meshes'] for r in mesh['primitives'])
    obs=load(out)
    assert all(any(ob.name==name for ob in obs) for name in m.nodes), [ob.name for ob in obs]
    if name=='ton_latch_hand':assert 'Reach' in obs[0].data.shape_keys.key_blocks
    print('VERIFIED',name,tris,'triangles',len(m.nodes),'meshes',flush=True)
    for a in bpy.data.armatures:a.pose_position='POSE'
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'masters'/f'{name}.blend'))
    for a in bpy.data.armatures:a.pose_position='REST'
    if p in CAST:
        h=max(v.co.z for ob in obs for v in ob.data.vertices)
        if name=="mali": render("mali_full",(0,0,.813),(-.75,3,.12),1.76)
        render(name,(0,0,h-.30),(.36,3,.04),.68)
    else:
        render(name,(.012,-.030,-.013),(-1,2,3),.19) if p==HANDS[1] else render(name,(0,0,-.05),(.15,-3,1.1),.48)


def hands(m,name):
    for part,mesh in m.nodes.items():
        for prim in mesh['primitives']:
            attr=prim['attributes']
            pos=m.read(attr['POSITION']);norm=m.read(attr['NORMAL'])
            x,y,z=pos.T*1000
            color=np.ones_like(pos)
            relief=np.zeros(len(pos))
            def dab(a,b,c,w,h,d):
                return np.exp(-((x-a)/w)**2-((y-b)/h)**2-((z-c)/d)**2)
            def knuckle(pad,crease):
                relief[:]+=.84*pad-.37*crease
                color[:]*=1-pad[:,None]*[.06,.29,.32]-crease[:,None]*[.37,.48,.52]
            if name=='ton_latch_hand':
                # Four different MCP arches. Follow dorsal skin, not bar clearance.
                for a,b,c in [(-25,24,27),(-7,27,24),(12,25,26),(29,18,31)]:
                    pad=dab(a,b+7,c+5,8,9,10)
                    crease=dab(a,b+7,c-4,7,7,1.8)+dab(a,b+6,c-7,6,7,1.2)
                    knuckle(pad,crease)
                    relief+=.56*dab(a+7,11,43,4,14,15)
                knuckle(dab(-31,-27,22,7,9,9),dab(-31,-27,16,6,7,2))
                color*=1-dab(23,-24,68,40,30,13)[:,None]*[.21,.24,.23]
            elif name=='recorder_grips':
                side=1 if part.endswith('R') else -1
                if len(pos)<500:
                    color*=np.array([.98,.79,.70])
                    relief+=.24
                else:
                    for i in range(4):
                        b=-21-17*i+(10 if side>0 else 0)
                        knuckle(dab(side*182,b,-22,8,7,12),dab(side*182,b,-31,8,7,2))
                        knuckle(dab(side*161,b,-51,11,8,9),dab(side*151,b,-55,2,6,7))
                        relief+=.55*dab(side*187,b-7,4,9,4,21)
                    knuckle(dab(side*161,-36,61,13,14,7),dab(side*151,-32,62,2,9,6))
                    color*=1-dab(side*183,-94,61,24,27,16)[:,None]*[.24,.29,.28]
            elif part.startswith('Grip phalanx'):
                u=(abs(x)-min(abs(x)))/np.ptp(abs(x))
                dorsal=np.clip(norm[:,2]*(1 if 'Thumb' not in part else -1),0,1)
                knuckle(np.exp(-((u-.74)/.20)**2)*dorsal,np.exp(-((u-.57)/.075)**2)*dorsal)
                color*=1-(1-u[:,None])**6*[.18,.29,.34]
            elif part.startswith('Distal nail'):
                u=(abs(x)-min(abs(x)))/np.ptp(abs(x))
                relief+=.28*np.sin(pi*u)
                color*=1-u[:,None]**2*[.32,.46,.53]
            elif part.startswith('Tailored'):
                v=(y-min(y))/np.ptp(y)
                fold=np.sin(23*v+z*.085)
                relief+=1.7*fold
                color*=.72+.22*fold[:,None]
            elif part.startswith('Double'):
                relief+=1.2
                color*=np.array([.85,.57,.32])
            else:
                side=1 if part.endswith('R') else -1
                knuckle(dab(side*132,-31,43,11,26,8),dab(side*140,-47,40,3,18,7))
            # Source morph deltas stay relative to the relieved Basis.
            attr['POSITION']=m.add(pos+norm*relief[:,None]*.001)
            attr['COLOR_0']=m.add(np.clip(color,0,1))

    if name=='fp_hands':
        for side,label in [(1,'R'),(-1,'L')]:
            t=Tailor(m)
            joints=[m.d['nodes'][i]['name'] for i in m.d['skins'][0]['joints']]
            wrist=joints.index('Wrist_'+label)
            for k,(x,y,z,r) in enumerate([(132,-49,29,13),(138,-60,27,20),(147,-70,24,21),
                                          (154,-77,21,22),(158,-80,20,25),(163,-85,18,27),
                                          (166,-88,17,27),(177,-101,15,24)]):
                for j in range(17):
                    a=2*pi*j/16
                    t.xyz.append((side*(x+r*.80*cos(a))*.001,(y+r*.59*cos(a))*.001,(z+r*.78*sin(a))*.001))
                    t.uv.append((j/16,k/7));t.joints.append([wrist,0,0,0]);t.weights.append([1,0,0,0])
                    shade=['bb805e','c78c6d','b67a55','805037','243e3a','936330','b98a4c','294a45'][k]
                    t.colors.append(rgb(shade)*(.84+.14*sin(a)))
                    if j and k:
                        q=k*17+j
                        for face in [(q-18,q-1,q),(q-18,q,q-17)]:
                            t.tris.append(face if side<0 else face[::-1])
            t.sew(m.nodes['Sculpted palm '+label],False)


def sheet():
    import subprocess
    subprocess.run(['python','-c', '''from PIL import Image, ImageDraw, ImageFont
from pathlib import Path
import sys
root=Path(sys.argv[1])
names=sys.argv[2:]
out=Image.new('RGB',(1920,1554),'#202829')
draw=ImageDraw.Draw(out)
font=ImageFont.truetype('arial.ttf',20)
for i,n in enumerate(names):
    x,y=i%4*480,i//4*518
    out.paste(Image.open(root/'work'/(n+'.png')),(x,y))
    draw.text((x+15,y+486),n.replace('_',' ').upper(),fill='#e0cba0',font=font)
out.save(root/'preview.png')''',str(ROOT),*[p.stem for p in CAST], 'mali_full',*[p.stem for p in HANDS]],check=True)
    for name in [p.stem for p in CAST+HANDS]+['mali_full']:
        (ROOT/'work'/f'{name}.png').unlink()
    if not any((ROOT/'work').iterdir()): (ROOT/'work').rmdir()

if __name__=="__main__":
    for p in CAST+HANDS:
        build(p)
    sheet()
