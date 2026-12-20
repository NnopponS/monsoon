"""Build review-only spirit variants from the untouched source GLBs."""
import json
import struct
import subprocess
from math import cos, sin, tau
from pathlib import Path
from tempfile import TemporaryDirectory
import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
ASSETS = HERE.parents[1] / 'assets'
SOURCES = [ASSETS/'ch1_boatman/boat_hauler.glb', *sorted((ASSETS/'models/enemies/ghosts').glob('*.glb'))]
INK,TEAL,RUST,GOLD,RICE,HEMP,MOSS,SLATE = (
    '172627','316360','9c4831','d79841','e0cba0','967045','4d7161','26313d')


class Detail:
    """Flat painted faces in Blender metres, with one rigid influence per vertex."""
    def __init__(self):
        self.points=[]
        self.faces=[]
        self.colors=[]
        self.weights={}
        self.bone=None

    def row(self,points):
        start=len(self.points)
        self.points.extend(points)
        ids=list(range(start,len(self.points)))
        if self.bone:
            self.weights.setdefault(self.bone,[]).extend(ids)
        return ids

    def face(self,indices,color,value):
        self.faces.append(indices)
        self.colors.append(tuple(min(1,value*(c/255)**2.2) for c in bytes.fromhex(color))+(1,))

    def tube(self,points,radii,color,n=6,twist=0):
        path=list(map(Vector,points))
        axis=Vector((0,1,0))
        for i,p in enumerate(path):
            t=(path[min(i+1,len(path)-1)]-path[max(i-1,0)]).normalized()
            if abs(axis.dot(t))>.98:
                axis=t.orthogonal()
            b=t.cross(axis).normalized()
            axis=b.cross(t)
            r=radii[i] if isinstance(radii,list) else radii
            ring=self.row(p+r*(axis*cos(a)+b*sin(a)) for a in
                          (tau*j/n+twist*i for j in range(n)))
            if i:
                for j in range(n):
                    self.face([prev[j-1],prev[j],ring[j],ring[j-1]],color,
                              (.63,1.15,.89,1,.72,1.25)[j%6])
            else:
                self.face(ring[::-1],color,.6)
            prev=ring
        self.face(prev,color,1.2)

    def loop(self,c,x,y,r,color,slope=0,dip=0,n=16):
        self.tube([(c[0]+x*cos(a),c[1]+y*sin(a),c[2]+slope*cos(a)-dip*sin(a)**2)
                   for a in (tau*i/n for i in range(n+1))],r,color,5)

    def rag(self,path,widths,color,trim=GOLD,side=1):
        # Folded strips, faded selvages, resist stripes and uneven dipped hems.
        fractions=(-1,-.89,-.56,-.21,.16,.48,.87,1)
        for i,((x,y,z),w) in enumerate(zip(path,widths)):
            end=i==len(path)-1
            ring=self.row((x+u*w,y+side*w*(.07,.08,.32,.08,.24,-.07,.2,.19)[j],
                           z+(w*(.45,.42,-.33,.22,-.92,-.31,.35,.27)[j] if end else u*w*.11))
                          for j,u in enumerate(fractions))
            if i:
                for j in range(7):
                    shade=(1,.7,1.18,.9,.59,1.04,1)[j]
                    dye=trim if j in (0,6) or (i==len(path)-2 and j!=4) else color
                    self.face([prev[j],prev[j+1],ring[j+1],ring[j]],dye,shade*(.42 if end else 1))
            prev=ring

    def mesh(self,scene):
        m=bpy.data.meshes.new('Hand painted bindings')
        m.from_pydata(self.points,[],self.faces)
        m.update()
        assert not m.validate()
        paint=m.color_attributes.new(name='Dye',type='FLOAT_COLOR',domain='CORNER')
        uv=m.uv_layers.new()
        for face,color in zip(m.polygons,self.colors):
            for j,k in enumerate(face.loop_indices):
                paint.data[k].color=color
                a=tau*j/face.loop_total
                uv.data[k].uv=(.5+.49*cos(a),.5+.49*sin(a))
        mat=bpy.data.materials.new('Flood dye')
        mat.use_nodes=True
        nodes=mat.node_tree.nodes
        v=nodes.new('ShaderNodeVertexColor')
        v.layer_name='Dye'
        mat.node_tree.links.new(v.outputs[0],nodes['Principled BSDF'].inputs['Base Color'])
        m.materials.append(mat)
        obj=bpy.data.objects.new(m.name,m)
        scene.collection.objects.link(obj)
        if self.weights:
            rig=next(o for o in scene.objects if o.type=='ARMATURE')
            for name,ids in self.weights.items():
                assert name in rig.data.bones
                obj.vertex_groups.new(name=name).add(ids,1,'REPLACE')
            obj.modifiers.new('Original rig','ARMATURE').object=rig
        return m


def hauler(d):
    # Crushed palm-leaf rain hat: pulled low toward the rope shoulder.
    d.bone='head'
    for i,(r,h) in enumerate([(.012,1.834),(.086,1.805),(.113,1.746),(.16,1.721),(.235,1.682),(.24,1.673)]):
        row=d.row((.008+r*cos(a),.015+r*.91*sin(a),
                   h-.026+r*(.22*cos(a)+.066*sin(3*a)-.07*sin(a)))
                  for a in (tau*j/20 for j in range(20)))
        if i:
            for j in range(20):
                d.face([prev[j],prev[j-1],row[j-1],row[j]],RUST if i==2 else INK if i==5 else HEMP,
                       (1.28,.94,.72,1,.88)[j%5])
        else:
            d.face(row,HEMP,1.2)
        if i==4:
            for j in range(0,20,2):
                d.tube([Vector(d.points[inner[j]])+Vector((0,0,.002)),
                        Vector(d.points[row[j]])+Vector((0,0,.002))],.0035,GOLD,4)
        if i==2:
            inner=row
        prev=row
    d.tube([(-.086,.033,1.655),(-.094,.074,1.534),(.006,.14,1.476),
            (.106,.082,1.533),(.104,.035,1.691)],.006,HEMP)
    d.bone='chest'
    d.rag([(-.13,-.06,1.38),(-.14,.035,1.468),(-.13,.14,1.388),(-.067,.176,1.29),
           (.02,.188,1.19),(.037,.185,1.163),(.13,.16,1.04)],
          [.075,.09,.083,.079,.065,.064,.054],RUST,RICE)
    for k in range(3):
        x=-.12-.033*k
        d.tube([(x,.015,1.44),(x-.065,.108,1.411),(x-.125,.14,1.305),
                (x-.126,.153,1.118-.035*k),(x-.086,.16,1.057-.035*k),
                (x-.032,.17,1.069-.033*k),(x+.033,.175,1.21),(x+.032,.143,1.39),
                (x+.018,.065,1.45),(x,.015,1.44)],.018,HEMP if k!=1 else GOLD,7,.31)
    for z in (1.385,1.403,1.421):
        d.loop((-.162,.118,z),.081,.052,.011,TEAL,.039,n=10)
    for k in range(3):
        for i in range(6):
            x=-.245-.033*k
            z=1.294-.031*i
            d.tube([(x+.013,.151+.002*i,z),(x,.159+.002*i,z-.008),
                    (x-.014,.153+.002*i,z-.017)],.0038,RICE,4)
    d.bone='pelvis'
    d.rag([(.125,.084,1.019),(.162,.158,.978),(.2,.16,.843),(.205,.149,.819),(.224,.123,.683)],
          [.055,.053,.055,.054,.042],RUST,RICE)


def belle(d):
    d.bone='Head_M'
    # Broken brass comb with enamel insets and a temple tassel.
    for j,(x,z) in enumerate([(-.19,1.764),(-.194,1.82),(-.153,1.829),(-.14,1.923),(-.088,1.895),(-.051,1.863)]):
        base=Vector((-.072,-.116,1.734))
        tip=Vector((x,-.073,z))
        mid=base.lerp(tip,.72)
        d.tube([base,mid,tip],[.008,.022,.002],GOLD,4)
        d.tube([base,mid+Vector((0,-.02,0)),tip],[.003,.009,.001],TEAL if j%2 else RUST,4)
    for j in range(3):
        x=-.11-.017*j
        d.tube([(-.083,-.135,1.754),(x,-.1,1.71),(x-.012,-.092,1.61-.035*j)],.004,GOLD,4)
        d.tube([(x-.012,-.092,1.61-.035*j),(x-.012,-.092,1.58-.035*j),
                (x-.029,-.09,1.494-.035*j)],[.007,.014,.002],RUST)
    d.bone='Chest_M'
    for j in range(2):
        d.tube([(-.082,-.045,1.51),(-.093,-.122,1.457),(-.049,-.178,1.409-.043*j),
                (.023,-.195,1.376-.043*j),(.108,-.156,1.42-.03*j),(.136,-.05,1.49)],
               .009,GOLD if j else RICE)
    d.bone='Root_M'
    d.loop((0,-.026,1.092),.138,.118,.014,RUST,-.036)
    for j in range(2):
        d.rag([(.094,-.109-.012*j,1.071),(.129+.04*j,-.137-.016*j,1.004),(.153+.074*j,-.141-.02*j,.874),
               (.163+.078*j,-.145-.019*j,.832),(.187+.113*j,-.143,.699),(.18+.143*j,-.123,.433+.152*j)],
              [.038,.052,.044,.041,.049,.037],TEAL if j else RUST,GOLD,-1)
    d.tube([(.073,-.13,1.073),(.109,-.142,1.056),(.147,-.131,1.036)],[.018,.035,.016],GOLD,6,.33)


def phrai(d):
    for s in (-1,1):
        d.tube([(s*.008,.105,1.674),(s*.027,.105,1.666),(s*.049,.088,1.681)],
               [.004,.015,.004],INK,5)
        d.tube([(s*.027,.114,1.667),(s*.03,.106,1.646),(s*.039,.088,1.609)],
               [.006,.005,.001],TEAL,4)
        d.tube([(s*.145,.085,.795),(s*.14,.098,.729),(s*.135,.1,.69)],[.025,.019,.016],MOSS)
        d.loop((s*.14,.098,.735),.024,.023,.007,HEMP,n=8)
    for j in range(4):
        x=.125-.066*j
        y=.184-.012*(j-2)**2
        d.rag([(x*.68,.111,1.058),(x*.83,.135,.73),(x,y,.346),(x+.014,y,.181),
               (x+.023,y,.132),(x+.012,y,.061+.021*(j%2))],
              [.036,.043,.049,.048,.047,.045],SLATE if j%2 else INK,TEAL)
    # Cloth and eelgrass caught against the flow.
    for j in range(4):
        x=-.08+.054*j
        d.rag([(x,.018,1.416),(x,.1,1.371),(x-.033,.115,1.203),(x-.056,.128,1.028),
               (x-.09,.152,.826),(x-.16,.166,.609),(x-.191,.16,.544),
               (x-.356+.041*j,.157,.489-.096*j),(x-.483+.053*j,.126,.563-.169*j)],
              [.045,.041,.038,.043,.073,.085,.087,.089,.073],(INK,TEAL,MOSS,TEAL)[j],SLATE if j%2 else MOSS)
    for j,reach in enumerate((.85,1,.97,.84,1.11,.93,.68,.58)):
        x=.065-.019*j
        d.tube([(x,.034,1.721),(x+.085,.062,1.621),(x+.115,.06,1.437),
                (x+.19,.061,1.244),(x+.33*reach,.056,1.17-.045*j),(x+.417*reach,.038,1.22-.074*j),
                (x+.48*reach,.052,1.15-.083*j+.08*sin(4*j))],[.019,.027,.035,.028,.021,.012,.001],
               INK if j%3 else SLATE,5)
    for j in range(3):
        d.loop((0,.012,1.438+.02*j),.137-.02*j,.101-.015*j,.012,HEMP if j==1 else MOSS,.032,.063)
    d.rag([(-.102,.041,1.47),(-.155,.123,1.352),(-.218,.133,1.27),(-.229,.138,1.242),
           (-.297,.143,1.198),(-.357,.133,1.016)],[.04,.055,.046,.046,.044,.028],TEAL,HEMP)


def preta(d):
    for s in (-1,1):
        for i in range(3):
            x=s*(.064+.026*i)
            d.tube([(x,.058,.023),(x,.122,.044),(x,.167-.017*i,.006)],
                   [.015,.018,.003],MOSS,5)
            d.loop((s*.09,0,.063+.037*i),.045,.044,.016,INK if i==2 else HEMP,.012*s,n=9)
        d.tube([(s*.014,.099,2.617),(s*.043,.093,2.609),(s*.072,.06,2.624)],
               [.006,.014,.005],INK,5)
        d.tube([(s*.064,.063,2.612),(s*.079,.05,2.559),(s*.043,.072,2.505)],
               [.009,.017,.003],MOSS,4)
        d.tube([(s*.21,.035,1.18),(s*.2,.045,1.097),(s*.2,.05,1.03)],[.025,.018,.021],MOSS)
        for z in (1.083,1.114):
            d.loop((s*.2,.043,z),.021,.022,.012,RUST,n=8)
    for j in range(5):
        d.loop((0,0,2.258+.031*j),.05,.051,.016,HEMP if j%2 else RUST,.019)
    for j in range(3):
        d.loop((0,.033,1.448+.031*j),.185+.016*j,.165+.014*j,.017,INK if j==1 else RUST,.038,.017)
    # Votive bib with long off-center marigold strings.
    for s in (-1,1):
        d.rag([(s*.065,.01,2.316),(s*.124,.073,2.209),(s*.157,.139,2.12),
               (s*.117,.155,1.955),(s*.096,.171,1.915),(s*.083,.241,1.759)],
              [.031,.048,.064,.055,.055,.049],RUST,HEMP)
    for j in range(3):
        x=.174+.06*j
        start=Vector((.055,0,2.312))
        for i in range(9-2*j):
            mid=Vector((x+.075*sin(i*.49+j*.2),.12,2.178-i*.095-.022*j))
            d.tube([start,mid],.009,HEMP,4)
            d.tube([mid+Vector((0,0,.046)),mid,mid-Vector((0,0,.047))],
                   [.018,.045,.015],GOLD if (i+j)%3 else RUST,5)
            start=mid
    for j in range(4):
        x=-.122+.079*j
        d.rag([(x,.186,1.495),(x,.181,1.362),(x-.03,.173,1.194),
               (x-.035,.17,1.16),(x-.082,.148,.733+.095*j)],
              [.05,.052,.056,.056,.039],TEAL if j%2 else INK,HEMP)


def stepsire(d):
    d.bone='spine4_skin'
    # Buttress roots biting into one shoulder; split and turn toward the light.
    for j,(dx,h) in enumerate([(-.058,.11),(.077,.24),(-.047,.105),(.021,.31),(-.101,.095)]):
        x=.14+.053*j
        fork=Vector((x+.13+dx,.026,2.072+.066*j))
        d.tube([(.081,-.137,1.716+.047*j),(x,-.132,1.861),(x+.064,-.071,1.985),
                fork,(x+.152+dx*1.8,.055,fork.z+h*.65),(x+.207+dx*2.5,.08,fork.z+h)],
               [.013,.043,.062,.045,.026,.002],INK if j%2 else MOSS,6,.23)
        d.tube([fork,(fork.x+.109,.023,fork.z+.018),(fork.x+.18+dx,.013,fork.z+h*.45)],
               [.033,.019,.002],HEMP if j==1 else INK,5)
        d.tube([(x,-.11,1.907),(x+.057,-.166,1.741),(x+.023,-.194,1.552-.029*j),
                (x+.045+dx,-.209,1.417-.035*j+h*.31)],[.027,.019,.012,.002],MOSS,5)
    d.bone='root_skin'
    for j in range(3):
        d.loop((0,-.039,1.21+.036*j),.271,.221,.021,HEMP if j!=1 else RUST,.069)
    for j in range(3):
        x=-.191+.092*j
        d.rag([(x,-.193,1.241),(x-.041,-.257,1.119),(x-.076,-.224,.936),
               (x-.081,-.209,.888),(x-.107,-.188,.52+.134*j)],
              [.064,.071,.069,.067,.057],TEAL if j==1 else INK,MOSS,-1)
    d.bone='wrist_RGT_skin'
    for i in range(3):
        d.loop((-.743,.09,1.278+.034*i),.079,.081,.018,RUST if i==1 else HEMP,-.052)
    d.rag([(-.724,.052,1.308),(-.731,-.023,1.204),(-.712,-.039,1.082),
           (-.701,-.042,1.048),(-.697,-.059,.839)],[.038,.05,.051,.05,.031],RUST,HEMP,-1)


def shadow(d):
    # Broken blessing threads pulled between the reaching palms.
    for j,(x,y,z) in enumerate([(-.6,.34,1.62),(.62,.62,1.39),(.22,.34,2.39),
                                 (-.8,.37,.37),(.65,.39,.48),(-.08,.58,1.01)]):
        s=1 if x>0 else -1
        for i in range(2):
            d.tube([(x,y,z),(.79*x,y*.81,z+.117+i*.064),(.49*x,.321,z+.171+i*.157),
                    (0,.155,1.635)],.01,RUST if i else GOLD,5)
        d.tube([(x,y,z),(x+.018*s,y+.041,z-.031),(x+.055*s,y+.098,z-.078)],
               [.023,.049,.014],GOLD,5)
        if j<3:
            d.rag([(x,y,z),(x+.099*s,y+.084,z-.103),(x+.156*s,y+.093,z-.221),
                   (x+.16*s,y+.093,z-.261),(x+.249*s,y+.1,z-.499)],
                  [.024,.059,.053,.052,.031],RUST,RICE)
    for j,reach in enumerate((.73,1,.68,.91,.82)):
        x=-.37+.052*j
        d.tube([(x*.6,.067,2.01),(x,.103,2.261),(x-.166*reach,.12,2.452-.049*j),
                (x-.398*reach,.144,2.481-.067*j),(x-.557*reach,.119,2.668-.092*j+.111*cos(j*3))],
               [.063,.079,.049,.021,.002],SLATE if j%2 else INK,5)

def load(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(path))
    bpy.context.view_layer.update()
    return bpy.context.scene

def unpack(path):
    raw=path.read_bytes()
    magic,version,size,length,kind=struct.unpack_from('<4sIII4s',raw)
    assert (magic,version,size,kind)==(b'glTF',2,len(raw),b'JSON')
    doc=json.loads(raw[20:20+length])
    assert raw[24+length:28+length]==b'BIN\0'
    return doc,bytearray(raw[28+length:])


def y_up(v):
    return v.x,v.z,-v.y


def export(src,dest,mesh,detail):
    # Never resample the original skin or animation. Append one Blender mesh
    # with the existing inverse binds, leaving every existing index unchanged.
    doc,blob=unpack(src)
    def accessor(values,kind,fmt='f',bounds=False):
        while len(blob)%4:
            blob.append(0)
        offset=len(blob)
        pack=struct.Struct('<'+str(len(values[0]))+fmt).pack
        for v in values:
            blob.extend(pack(*v))
        views=doc['bufferViews']
        views.append(dict(buffer=0,byteOffset=offset,byteLength=len(blob)-offset))
        a=dict(bufferView=len(views)-1,componentType=5126 if fmt=='f' else 5123,
               count=len(values),type=kind)
        if bounds:
            a.update(min=list(map(min,zip(*values))),max=list(map(max,zip(*values))))
        doc['accessors'].append(a)
        return len(doc['accessors'])-1

    loops=mesh.loops
    pos=[y_up(mesh.vertices[k.vertex_index].co) for k in loops]
    normals=[y_up(p.normal) for p in mesh.polygons for _ in p.loop_indices]
    assert all(sum(x*x for x in v)>.99 for v in normals)
    attrs=dict(POSITION=accessor(pos,'VEC3',bounds=True),
               NORMAL=accessor(normals,'VEC3'),
               COLOR_0=accessor([tuple(c.color) for c in mesh.color_attributes['Dye'].data],'VEC4'),
               TEXCOORD_0=accessor([tuple(c.uv) for c in mesh.uv_layers.active.data],'VEC2'))
    node=dict(name=mesh.name,mesh=len(doc['meshes']))
    if detail.weights:
        joints=[doc['nodes'][i]['name'] for i in doc['skins'][0]['joints']]
        weights={idx:joints.index(name) for name,ids in detail.weights.items() for idx in ids}
        attrs['JOINTS_0']=accessor([(weights[k.vertex_index],0,0,0) for k in loops],'VEC4','H')
        attrs['WEIGHTS_0']=accessor([(1,0,0,0)]*len(loops),'VEC4')
        node['skin']=0
    indices=accessor([(i,) for t in mesh.loop_triangles for i in t.loops],'SCALAR','H')
    prim=dict(attributes=attrs,indices=indices,material=len(doc['materials']))
    doc['materials'].append(dict(name='Flood dye',doubleSided=True,
                                 pbrMetallicRoughness=dict(roughnessFactor=.78,metallicFactor=0)))
    doc['meshes'].append(dict(name=mesh.name,primitives=[prim]))
    doc['scenes'][doc.get('scene',0)]['nodes'].append(len(doc['nodes']))
    doc['nodes'].append(node)
    doc['buffers'][0]['byteLength']=len(blob)
    text=json.dumps(doc,separators=(',',':')).encode()
    text+=b' '*(-len(text)%4)
    blob+=b'\0'*(-len(blob)%4)
    dest.write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(text)+len(blob),len(text),b'JSON')
                     +text+struct.pack('<I4s',len(blob),b'BIN\0')+blob)
    before,old=unpack(src)
    after,new=unpack(dest)
    assert new[:len(old)]==old
    for key in ('nodes','meshes','skins','animations','materials','images','accessors','bufferViews'):
        original=before.get(key,[])
        assert after.get(key,[])[:len(original)]==original
    return sum(after['accessors'][p['indices']]['count']//3
               for m in after['meshes'] for p in m['primitives'])

def render(scene,path,side):
    bounds = [o.matrix_world @ Vector(v) for o in scene.objects if o.type=='MESH' and o.visible_get() for v in o.bound_box]
    lo,hi = (Vector(map(f,zip(*bounds))) for f in [min,max])
    center = (lo+hi)/2
    bpy.ops.object.camera_add(location=center+Vector((.14,side,.018))*(hi-lo).length*2)
    cam=scene.camera=bpy.context.object
    cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler()
    cam.data.type='ORTHO'
    cam.data.ortho_scale=max(hi.z-lo.z,1.2*(hi.x-lo.x+.14*(hi.y-lo.y)))*1.11
    scene.render.engine='CYCLES'
    scene.cycles.device='CPU'
    scene.cycles.samples=2
    scene.world=bpy.data.worlds.new('Neutral')
    scene.world.use_nodes=True
    scene.world.node_tree.nodes['Background'].inputs[0].default_value=(.37,.37,.37,1)
    for r,e in [((.95,0,side*.55+(tau/2 if side>0 else 0)),3.4),((1.2,0,2.6+(tau/2 if side>0 else 0)),4)]:
        bpy.ops.object.light_add(type='SUN',rotation=r)
        bpy.context.object.data.energy=e
    scene.render.resolution_x=560
    scene.render.resolution_y=680
    scene.render.resolution_percentage=100
    scene.render.filepath=str(path)
    bpy.ops.render.render(write_still=True)

SHEET="""
from pathlib import Path
import sys
from PIL import Image, ImageDraw, ImageFont
sheet=Image.new('RGB',(1680,1456),'#172627')
draw=ImageDraw.Draw(sheet)
font=ImageFont.truetype('arial.ttf',21)
for i,name in enumerate(sys.argv[3:]):
    x,y=(i%3)*560,(i//3)*728
    sheet.paste(Image.open(Path(sys.argv[1])/(name+'.png')),(x,y))
    draw.text((x+24,y+691),name.replace('_',' ').upper(),fill='#e0cba0',font=font)
sheet.save(sys.argv[2])
"""


def build():
    recipes=[hauler,belle,phrai,preta,stepsire,shadow]
    for folder in ['masters','exports']:
        (HERE/folder).mkdir(exist_ok=True)
    with TemporaryDirectory(dir=HERE) as tmp:
        for src,recipe in zip(SOURCES,recipes,strict=True):
            scene=load(src)
            bpy.context.preferences.filepaths.save_version=0
            detail=Detail()
            recipe(detail)
            mesh=detail.mesh(scene)
            bpy.ops.file.pack_all()
            bpy.ops.wm.save_as_mainfile(filepath=str(HERE/'masters'/src.with_suffix('.blend').name),compress=True)
            dest=HERE/'exports'/src.name
            count=export(src,dest,mesh,detail)
            added=len(mesh.loop_triangles)
            scene=load(dest)
            obj=scene.objects['Hand painted bindings']
            assert len(obj.data.loop_triangles)==added
            if detail.weights:
                assert obj.find_armature()
                assert all(abs(sum(g.weight for g in v.groups)-1)<1e-5 for v in obj.data.vertices)
            print('VERIFIED',src.stem,count,'triangles, added',added,flush=True)
            render(scene,Path(tmp)/(src.stem+'.png'),-1 if recipe in (belle,stepsire) else 1)
        subprocess.run(['python','-c',SHEET,tmp,str(HERE/'preview.png'),*(p.stem for p in SOURCES)],check=True)


build()
