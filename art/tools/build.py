"""Monsoon equipment. Run with Blender 5.2 from the project root; Python on PATH supplies Pillow."""
from pathlib import Path
from math import sin, cos, pi
from tempfile import TemporaryDirectory
import subprocess
import sys

HERE = Path(__file__).resolve().parent
ASSETS = HERE.parents[1] / 'assets'
SOURCES = {
    p.stem: p for p in [
        ASSETS/'models/weapons/reel_recorder.glb',
        ASSETS/'ch1_gate/forge_pull.glb',
        *(ASSETS/f'ch1_p00/{s}.glb' for s in
          'room_set fon_cassette unlabelled_cassette owner_mark wet_packet_closed wet_packet_open woven_cloth'.split()),
        *(ASSETS/f'models/props/{s}.glb' for s in 'cassette oilcan battery club knife flaregun'.split())
    ]
}
INK, TEAL, RUST, GOLD, PAPER = '#172627', '#316360', '#9c4831', '#d79841', '#e0cba0'
STEEL, DARK, LIGHT, RED = '#879893', '#47352c', '#ffe7b4', '#c94e25'


def paint(folder):
    """Retain story lettering. All dimensions here are normalized to a 1000-unit sheet."""
    from PIL import Image, ImageDraw, ImageFont
    from random import Random
    rng = Random(47)
    def font(n):
        return ImageFont.truetype('tahomabd.ttf', n)

    for name in ('fon_cassette', 'unlabelled_cassette', 'owner_mark', 'wet_packet_closed',
                 'wet_packet_open', 'woven_cloth', 'cassette', 'oilcan', 'battery'):
        path = folder/f'{name}.png'
        if path.exists():
            im = Image.open(path).convert('RGB')
            size = im.size
            im = im.resize((1000, 1000))
        else:
            size = (768, 384) if name == 'cassette' else (768, 192)
            im = Image.new('RGB', (1000, 1000), PAPER)
        d = ImageDraw.Draw(im, 'RGBA')
        if name.startswith('wet'):
            # Capillary edge and an old tea ring, clear of the address.
            for h, alpha in ((112, 45), (100, 24), (60, 30)):
                bank = [(x, 1000-h*(.63+.31*cos(x/72)+.12*sin(x/13))+rng.randrange(-7, 7))
                        for x in range(0, 1001, 5)]
                d.polygon([(0,1000), *bank, (1000,1000)], (77,44,20,alpha))
                d.line(bank, (73,39,20,60), 3)
            d.arc((668,586,1030,1140), 144, 282, (95,41,19,48), 9)
            d.line((0,800,143,1000), (245,217,154,149), 5)
            d.line((0,808,138,1000), (82,43,24,115), 3)
        elif name == 'owner_mark':
            d.line((76,78,915,78), GOLD, 5)
            d.line((84,925,908,925), INK, 5)
            for i in range(65):
                x, y = rng.randrange(990), rng.choice([58, 876])+rng.randrange(62)
                d.line((x,y,x+12,y-10), (232,186,115,143), 4)
        elif name == 'woven_cloth':
            # Continuous selvage and alternating running stitches, tiled at UV boundaries.
            for x in (15, 985):
                d.line((x,0,x,1000), (18,31,34,162), 23)
                for y in range(0,1000,20):
                    d.line((x-1,y,x+1,y+12), PAPER, 3)
            for y in range(0,1000,6):
                d.line((0,y,1000,y), (238,192,138,29), 2)
        elif name in ('battery','oilcan'):
            im.paste(TEAL if name=='battery' else RUST, (0,0,1000,1000))
            for offset in (0,500):
                d.polygon([(offset,0),(offset+175,0),(offset+63,1000),(offset,1000)], INK)
                d.line((offset+187,0,offset+75,1000), GOLD, 19)
                title, spec = ('D', '1.5 V') if name=='battery' else ('OIL', 'SAE 40')
                block = Image.new('RGBA',(395,200))
                t = ImageDraw.Draw(block)
                t.text((12,-20), title, font=font(134), fill=LIGHT)
                t.text((15,130), spec, font=font(47), fill=GOLD)
                block = block.resize((276,820))
                im.paste(block,(offset+195,80),block)
                if name=='battery':
                    d.rectangle((offset+23,392,offset+96,460), LIGHT)
                    d.rectangle((offset+51,276,offset+67,576), LIGHT)
                else:
                    d.polygon([(offset+60,280),(offset+95,530),(offset+60,671),(offset+23,530)], GOLD)
            for y in (18,960):
                d.line((0,y,1000,y), PAPER, 19)
        else:
            if name == 'cassette':
                d.rectangle((0,0,1000,213), INK)
                d.rectangle((0,214,1000,268), GOLD)
                d.rectangle((0,269,1000,311), RED)
                d.rectangle((0,851,1000,1000), TEAL)
                for x in range(540,782,41):
                    d.polygon([(x,0),(x+20,0),(x-60,210),(x-80,210)], RUST)
                for text, x, y, w, h in [('A   NORMAL / I',35,30,394,135), ('C60',788,18,182,168),
                                          ('LOW NOISE',40,868,248,99)]:
                    mask = Image.new('L',(font(70).getbbox(text)[2]+1,100))
                    ImageDraw.Draw(mask).text((0,0),text,255,font(70))
                    im.paste(LIGHT,(x,y,x+w,y+h),mask.crop(mask.getbbox()).resize((w,h)))
            elif name=='fon_cassette':
                for x in range(550,748,32):
                    d.polygon([(x,361),(x+14,361),(x-20,418),(x-34,418)], TEAL)
                d.text((705,185),'A',fill=RUST,font=font(58))
                d.line((66,90,780,90), RUST, 7)
            else:
                # Do not identify the second tape. Leave adhesive ghosts instead.
                d.polygon([(92,112),(213,112),(185,139),(125,172)], (42,39,33,147))
                d.line((90,112,221,112), (233,215,175,127), 6)
            for i in range(135):
                x, y = rng.choice((rng.randrange(20,115), rng.randrange(858,969))), rng.randrange(80,845)
                d.line((x,y,x+rng.randrange(2,24),y-5),rng.choice(((40,32,22,102),(244,204,153,121))),rng.randrange(2,6))
        im.resize(size, Image.Resampling.LANCZOS).save(path)


def sheet(folder):
    from PIL import Image, ImageDraw, ImageFont
    page = Image.new('RGB',(1800,2200),'#353836')
    d = ImageDraw.Draw(page)
    font = ImageFont.truetype('tahomabd.ttf',21)
    for i, name in enumerate(SOURCES):
        x,y = i%3*600, i//3*440
        with Image.open(folder/f'{name}-view.png') as frame:
            page.paste(frame,(x,y))
        d.text((x+17,y+405),f'{i+1:02}',GOLD,font)
        d.text((x+60,y+405),name.replace('_',' ').upper(),PAPER,font)
    page.save(HERE/'preview.png')


if 'bpy' not in sys.modules and '--pillow' in sys.argv:
    (paint if sys.argv[-1]=='paint' else sheet)(Path(sys.argv[-2]))
    sys.exit()

import bpy
from mathutils import Vector


# Work in measured glTF millimetres, +Y up; map once into Blender metres.
def xyz(p):
    x,y,z = p
    return Vector((x,-z,y)) * .001


def game(v):
    return Vector((v.x,v.z,-v.y))*1000


def color(s):
    return tuple((int(s[i:i+2],16)/255)**2.2 for i in (1,3,5)) + (1,)


X,Y,Z = Vector((1,0,0)),Vector((0,1,0)),Vector((0,0,1))


class Parts:
    """Batch solid parts that share a pivot into one painted mesh."""
    def __init__(self):
        self.faces = []

    def face(self, pts, tint):
        self.faces.append((list(pts),tint))

    def bridge(self, a, b, tint):
        for i in range(len(a)):
            self.face([a[i-1],a[i],b[i],b[i-1]],tint)

    def rod(self, p, q, r, tint, n=10, end=None):
        axis = (Vector(q)-Vector(p)).normalized()
        u = (X if abs(axis.x)<.9 else Y)
        v = axis.cross(u).normalized()
        u = v.cross(axis)
        angles = [2*pi*i/n for i in range(n)]
        unit = [cos(a)*u+sin(a)*v for a in angles]
        a = [Vector(p)+r*w for w in unit]
        b = [Vector(q)+(end or r)*w for w in unit]
        self.bridge(a,b,tint)
        self.face(reversed(a),tint)
        self.face(b,tint)

    def box(self, center, dims, tint, u=X, v=Y):
        w = u.cross(v)
        dx,dy,dz = dims
        a,b = [[Vector(center)+(i*dx*u+j*dy*v+k*dz*w)*.5
                for i,j in ((-1,-1),(1,-1),(1,1),(-1,1))] for k in (-1,1)]
        self.bridge(a,b,tint)
        self.face(reversed(a),tint)
        self.face(b,tint)

    def finish(self, name, pivot=(0,0,0), parent=None):
        verts, polys, cols = [], [], []
        for pts,tint in self.faces:
            polys.append(list(range(len(verts),len(verts)+len(pts))))
            verts.extend(xyz(p)-xyz(pivot) for p in pts)
            cols.extend([color(tint)]*len(pts))
        obj = mesh(name,verts,polys)
        obj.location = xyz(pivot)
        if parent:
            obj.parent = bpy.data.objects[parent]
            obj.matrix_parent_inverse = obj.parent.matrix_world.inverted()
        attr = obj.data.color_attributes.new(name='Pigment',type='BYTE_COLOR',domain='CORNER')
        for loop,c in zip(attr.data,cols):
            loop.color = c
        mat = bpy.data.materials.get('Hand enamel')
        if not mat:
            mat = bpy.data.materials.new('Hand enamel')
            mat.use_nodes = True
            tree = mat.node_tree
            bs = tree.nodes.get('Principled BSDF')
            bs.inputs['Roughness'].default_value = .48
            bs.inputs['Metallic'].default_value = .23
            vc = tree.nodes.new('ShaderNodeVertexColor')
            vc.layer_name = 'Pigment'
            tree.links.new(vc.outputs[0],bs.inputs['Base Color'])
        obj.data.materials.append(mat)
        return obj


def mesh(name,verts,polys):
    data = bpy.data.meshes.new(name)
    data.from_pydata(verts,[],polys)
    data.update()
    obj = bpy.data.objects.new(name,data)
    bpy.context.collection.objects.link(obj)
    return obj


def printed(name, folder, rows):
    # Left to right across the outside, bottom to top.
    verts = [xyz(p) for row in rows for p in row]
    n = len(rows[0])
    obj = mesh('Screen print',verts,[(i,i+1,n+i+1,n+i) for i in range(n-1)])
    uv = obj.data.uv_layers.new()
    for loop in obj.data.loops:
        i = loop.vertex_index
        uv.data[loop.index].uv = (i%n/(n-1),i//n)
    mat = bpy.data.materials.new('Worn lithograph')
    mat.use_nodes = True
    tree = mat.node_tree
    tex = tree.nodes.new('ShaderNodeTexImage')
    tex.image = bpy.data.images.load(str(folder/f'{name}.png'))
    tex.image.pack()
    tree.links.new(tex.outputs['Color'],tree.nodes['Principled BSDF'].inputs['Base Color'])
    obj.data.materials.append(mat)


def recorder(clearance=False):
    panel = Parts()
    for x,side in [(-88,'L'),(17,'R')]:
        wheel = Parts()
        hub = Vector((x,43,59))
        for i in range(3):
            a = i*2*pi/3
            u,v = X*cos(a)+Y*sin(a), Y*cos(a)-X*sin(a)
            wheel.box(hub+u*16+9.3*Z,(15,2.8,1.2),GOLD if i==0 else STEEL,u,v)
            wheel.rod(hub+u*21+8*Z,hub+u*21+10*Z,1.9,INK,8)
            wheel.box(hub+u*21+10.1*Z,(2.3,.48,.4),PAPER,u,v)
        for r,h,k,t in ((8.4,10,14,INK),(6.8,14,16,GOLD),(4,16,16.8,DARK)):
            wheel.rod(hub+h*Z,hub+k*Z,r,t,12)
        wheel.box(hub+17*Z,(6,1.3,.6),STEEL)
        wheel.finish('Take-up dog '+side,hub,'Reel_'+side)

    # Tape exits below each flange, over two guides to a shielded head.
    tape = [(-110,30),(-99,-2),(-94,-5),(24,-5),(29,-2),(39,30)]
    if clearance:
        # Use a thin strip inside the axial gap from 61.77 to 63.5 mm.
        tape = [(-111.53,35.80),(-100.24,-.90),(-98.55,-3.55),(-94,-5.5),
                (24,-5.5),(28.55,-3.55),(30.24,-.90),(40.53,35.80)]
    for (x,y),(xx,yy) in zip(tape,tape[1:]):
        u = Vector((xx-x,yy-y,0))
        panel.box(((x+xx)/2,(y+yy)/2,62.62 if clearance else 59),(u.length+.5,1,1.2 if clearance else 7),DARK,u.normalized(),Z.cross(u.normalized()))
    for x in (-94,24):
        for r,z,h,t in [(6,54,63,STEEL),(7,63,65,GOLD),(3,65,66,INK)]:
            panel.rod((x,1,z),(x,1,h),r,t,12)
    panel.box((-35,-10,58),(41,9,10),TEAL)
    panel.box((-35,-10,63),(33,6,3),STEEL)
    panel.box((-35,-10,65),(19,2,1),INK)
    panel.box((-18,-69,50),(159,10,3),INK)
    for i in range(17):
        panel.box((-94+9*i,-69,51.7),(5,1,1),STEEL if i%4 else GOLD)
    panel.box((58,-31,50),(102,19,4),INK)
    for i in range(5):
        x = 18+20*i
        key = Parts()
        key.box((x,-31,54),(17,14,7),[RUST,TEAL,GOLD,TEAL,STEEL][i])
        key.box((x,-37,58),(16,1.8,1.3),LIGHT if i==2 else DARK)
        if i==0:
            key.rod((x,-31,57),(x,-31,58.5),3.9,RED)
        elif i==4:
            key.box((x,-31,58),(7,7,1.3),INK)
        else:
            for k in ([0] if i==2 else [-3,3]):
                c = Vector((x+k,-31,57.7))
                u = -X if i==1 else X
                key.face([c-2*u-4*Y,c+4*u,c-2*u+4*Y],INK if i==2 else PAPER)
            if i==2:
                key.face([(51,-36,57.8),(57,-35,57.8),(52,-33,57.8)],LIGHT)
        key.finish(['Record','Reverse','Play','Fast wind','Stop'][i],(x,-24,50),'reel_recorder')
    for y in range(-10,57,11):
        panel.box((104,y-1.3,57.9),(44,.75,.6),STEEL)
    panel.finish('Tape path and index',parent='reel_recorder')
    grip = Parts()
    for x in range(-27,30,7):
        grip.box((x,127.6,-7),(7.4,13,13),RUST if x in (-27,29) else TEAL)
        grip.box((x,127.6,.1),(1.2,12,1),DARK)
    grip.finish('Handle binding',(0,83,-4),'CarryHandleHinge')


def pull():
    p = Parts()
    for x in (-41,49):
        for a,b,r,t in ((174.9,180,17,INK),(180,183,15,RUST),(183,184,14,GOLD)):
            p.rod((x,-39,a),(x,-39,b),r,t,12)
        for s in (-1,1):
            c = Vector((x,-39+s*14.5,177.5))
            p.rod(c,c+3*Z,2.3,STEEL,6)
    for x in (-24,-20,26,30):
        p.rod((x,-39,204),(x+2,-39,204),13.25,GOLD if x in (-20,26) else DARK,16)
    for x,y,w in [(-12,-36,16),(-5,-38,13),(9,-37,6)]:
        p.face([(x,y,216.6),(x+w,y-.3,216.6),(x+3,y+1,216.4)],STEEL)
    p.finish('Keeper shoes and peened ends')


def room():
    p = Parts()
    p.box((-289,780.3,-233),(291,.4,105),'#855535')
    p.box((-290,780.6,-234),(279,.25,94),'#a0704a')
    for h in (788,963):
        p.box((-290,h,-191),(273,3,8),DARK)
    for y,angle in [(830,.7),(879,2.3)]:
        p.rod((-200,y,-174),(-200,y,-171),8,INK,12)
        u = X*cos(angle)+Y*sin(angle)
        p.box(Vector((-200,y,-170.5))+4*u,(8,2,1),LIGHT,u,Z.cross(u))
    p.box((-312,927,-182),(2,37,2),RED)
    for x in (-409,-171):
        for y in (800,956):
            p.rod((x,y,-189),(x,y,-185),3.3,GOLD,8)
            p.box((x,y,-185),(4,.9,1),DARK)
    p.box((-93,794,-270),(13,15,27),TEAL)
    p.box((-102,798,-270),(29,2,18),GOLD)
    for x in (-112,-108,-104):
        p.box((x,799,-270),(1,.6,11),DARK)
    # Raised key legends on the desk telephone.
    for i,bits in enumerate([6,91,79,102,109,125,7,127,111,99,63,118]):
        x,z = 32+i%3*30,-248+i//3*18
        h = 848.2-i//3
        for k,(dx,dz) in enumerate(((0,-4),(3,-2),(3,2),(0,4),(-3,2),(-3,-2),(0,0))):
            if bits & (1<<k):
                w,b = (.5,2) if dx else (3,.5)
                p.face([(x+dx+w*i,h,z+dz+b*j) for i,j in ((-1,1),(1,1),(1,-1),(-1,-1))],INK)
    p.finish('Radio trim and telephone repair')


def tape(name,folder):
    p = Parts()
    prop = name=='cassette'
    if prop:
        # Legacy packs are edge-on in world space. Re-seat vertices without changing the nodes.
        from mathutils import Matrix
        for node in ('reelpack','hub','reelpack.001','hub.001'):
            bpy.data.objects[node].data.transform(Matrix.Rotation(-pi/2,4,'X'))
        printed(name,folder,[[(x,7.53,z) for x in (-40.9,40.9)] for z in (15.9,-23.6)])
    z = -1.28 if prop else 1.5
    h = 8.09 if prop else 12.62
    for s in (-1,1):
        x = s*(23 if prop else 26.6)
        if prop:
            p.rod((x,7.9,z),(x,h,z),7.3,PAPER,12)
            p.rod((x,h,z),(x,h+.16,z),4.8,INK,12)
            for i in range(6):
                a = pi*i/3
                u = X*cos(a)+Z*sin(a)
                p.box(Vector((x,h+.23,z))+4.1*u,(2.2,1.7,.21),PAPER,u,Y.cross(u))
        else:
            p.rod((x,h-.3,z),(x,h,z),2.68,INK,12)
        for k in (-1,1):
            cx,cz = s*(44 if prop else 43.8), k*(25.6 if prop else 26.5)
            ht = 7.1 if prop else 12.32
            p.box((cx,ht,cz),(2.8,.18,.47),INK)
            p.box((cx,ht,cz),(.44,.18,1.9),INK)
        p.rod((s*19,h-2,26),(s*19,h-.6,26),2.6 if prop else 2.1,INK,10)
        p.rod((s*19,h-.61,26),(s*19,h-.5,26),1.35,STEEL,8)
    for i in range(-3,4):
        p.box((i*2.4,h-.4 if prop else 11.94,z),(0.39,.21,4 if i%3==0 else 2),GOLD)
    p.finish('Index gauge and shell fittings')


def plaque():
    p = Parts()
    p.box((0,.44,0),(73.3,.76,18.3),DARK)
    for x in (-30,30):
        p.rod((x,1,0),(x,1.5,0),1.65,GOLD,10)
        p.box((x,1.53,0),(2.4,.2,.44),DARK)
    p.finish('Countersunk pair')


def fabric(name):
    obj = bpy.data.objects[name]
    cloth = name=='woven_cloth'
    knots = {}
    for vert in obj.data.vertices:
        x,y,z = game(vert.co)
        if cloth:
            # Gather the overhang only, so recorder seating remains unchanged.
            drop = max(0,min(1,(z-220)/80))
            y += drop*(4*sin(x/30)+3*sin(x/18))
            z += drop*(9*sin(x/23+.007*y)+5*sin(x/11))
            if y < 680:
                key = round((x+210)/13.2)
                if key not in knots or knots[key][1]<y:
                    knots[key] = Vector((x,y,z))
        else:
            crease = max(0,(z-x-143)/46)
            y += 25*crease**2
            x += 6*crease**2
            z -= 6*crease**2
            if name=='wet_packet_open' and x>110:
                y += max(0,y-11)*.65
        vert.co = xyz((x,y,z))
    obj.data.update()
    if cloth:
        p = Parts()
        for k,root in sorted(knots.items()):
            p.rod(root-4*Y,root+Y,2.9,GOLD if k%4==0 else DARK,5)
            for j in (-1,1):
                p.rod(root-3*Y,root+Vector((j*4,-17-4*sin(k),2)),1.9,PAPER if j==1 else RUST,4,.65)
        p.finish('Twisted warp knots')


def small_can(name,folder):
    oil = name=='oilcan'
    r = 45.4 if oil else 17.45
    n = 12
    printed(name,folder,[[(r*sin(2*pi*i/n-pi/2),h,r*cos(2*pi*i/n-pi/2)) for i in range(n+1)]
                         for h in ((76,119) if oil else (18.8,43.6))])
    p = Parts()
    if oil:
        # Fill the air at both ends of the carry wire and the off-axis nozzle cap.
        for x in (-36,4.5):
            p.rod((x,129,3),(x,152,-5),2.4,STEEL,6)
        p.rod((36,171,0),(49,172,0),7.6,DARK,8)
        p.rod((45,165,0),(51,176,0),9.5,GOLD,10)
        p.rod((-18,139,0),(-18,143,0),13,INK,12)
        p.box((-18,143,0),(19,2,3),GOLD)
        p.rod((0,13,0),(0,16,0),46,DARK,12)
        for x in (-21,0,21):
            z = 45 if not x else 39
            p.box((x,43,z),(4,36,3),RUST)
    else:
        p.rod((0,61,0),(0,62,0),9.2,INK,12)
        p.rod((0,62,0),(0,63,0),6,GOLD,10)
        for y,h in ((6,1),(49,6),(57,1)):
            p.rod((0,y,0),(0,y+h,0),16.6,GOLD if h==1 else RUST,16)
        p.box((0,52,16.65),(4,.9,.64),LIGHT)
        p.box((0,52,16.65),(.9,4,.64),LIGHT)
    p.finish('Crimp and seal')


def club():
    p = Parts()
    for k in range(4):
        y = 44+28*k
        p.rod((0,y-11,0),(0,y+11,0),30.5-.4*k,TEAL if k!=2 else RUST,12)
        p.rod((0,y-7,0),(0,y-4,0),31-.4*k,INK,12)
    p.rod((0,151,0),(0,167,0),30,INK,12)
    p.rod((0,163,0),(0,170,0),31,GOLD,12)
    p.finish('Bound grip',(0,85,0))
    m = Parts()
    for y,h,t in [(534,5,INK),(541,27,RUST),(570,9,GOLD)]:
        m.rod((0,y,0),(0,y+h,0),25,t,12)
    for i in range(14):
        a = pi*(2*i+1)/14
        u,v = X*cos(a)-Z*sin(a), X*sin(a)+Z*cos(a)
        def grain(offset,y):
            return u*offset+Y*y+v*((28-8*y/620)*cos(pi/14)+.14)
        y = 270+76*sin(7.7*i)
        m.face([grain(-3,y),grain(1,y+38),grain(2,y+158)],DARK if i%3 else '#ce9662')
        m.face([grain(-2,450),grain(1,481),grain(-1,536)],'#734729')
    m.finish('Head binding')


def knife():
    bs = bpy.data.materials['bladesteel'].node_tree.nodes['Principled BSDF']
    bs.inputs['Metallic'].default_value = .46
    bs.inputs['Roughness'].default_value = .44
    p = Parts()
    for x in (-132,-74,-37):
        p.rod((x,30,-15),(x,30,15),4,GOLD,8)
        p.rod((x,30,-15.3),(x,30,15.3),1.9,DARK,6)
    for x in (-115,-108,-101):
        p.rod((x,30,0),(x+6,30,0),15.6,TEAL if x!=-108 else INK,12)
    for s in (-1,1):
        edge = [(6,-1),(100,-12.5),(220,-25.4),(300,-25.5)]
        for (x,y),(xx,yy) in zip(edge,edge[1:]):
            pts = [(x,y,s*3.14),(xx,yy,s*3.14),(xx,yy+9,s*3.14),(x,y+10,s*3.14)]
            p.face(pts[::s],'#e9e0cb')
        for i in range(3):
            x = 30+i*6
            p.face([(x,31,3.25*s),(x+4,31,3.25*s),(x+9,49,3.25*s)][::s],DARK)
        for x,y,w in [(77,12,48),(169,32,41),(149,39,13),(195,3,65),(65,7,19)]:
            p.face([(x,y,3.2*s),(x+w,y+1,3.2*s),(x+6,y+2,3.2*s)][::s],STEEL)
    p.finish('Honed edge and pinned scales')


def flare():
    p = Parts()
    for z,h,r,t in ((-152,10,32,RUST),(-87,9,34,GOLD),(22,8,32,RED),(76,9,32,STEEL),(92,19,32,RUST)):
        p.rod((0,240,z),(0,240,z+h),r,t,12)
    p.rod((0,240,109),(0,240,112),26,INK,12)
    p.box((0,273,78),(12,12,24),GOLD)
    p.box((0,290,81),(6.5,5,2),RED)
    guard = [(0,132,4),(0,102,51),(0,61,42),(0,46,-24)]
    for a,b in zip(guard,guard[1:]):
        p.rod(a,b,6,INK,8)
    p.box((0,111,5),(19,21,24),RUST)
    for side in (-1,1):
        u = Vector((0,.309,.951))
        v = Vector((0,-.951,.309))
        c = Vector((26*side,14.9,-44.8))
        for i in range(-3,4):
            p.box(c+14*i*v,(42,10,3),TEAL if i%2 else INK,u,v)
        for i in (-1,1):
            a = c+35*i*v
            p.rod(a,a+3*side*X,4.5,GOLD,8)
        p.rod((side*34,190,-20),(side*38,190,-20),10,GOLD,10)
        p.box((side*38,190,-20),(2,3,13),DARK)
    p.finish('Break hinge and grip checkering')
    latch = Parts()
    latch.rod((-11,221,-116),(11,221,-116),9,STEEL,8)
    latch.rod((0,221,-116),(0,246,-152),7,INK,8)
    latch.box((0,248,-151),(27,8,14),RED)
    latch.finish('Thumb latch',(0,221,-116))


def load(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.import_scene.gltf(filepath=str(path))
    bpy.context.view_layer.update()
    return {o.name:(o.matrix_world.copy(),o.parent.name if o.parent else None) for o in bpy.context.scene.objects}


def triangles():
    return sum(len(o.data.loop_triangles) for o in bpy.context.scene.objects if o.type=='MESH')


def render(name,folder):
    scene = bpy.context.scene
    scene.render.engine = 'CYCLES'
    scene.cycles.device = 'CPU'
    scene.cycles.samples = 2
    scene.cycles.use_denoising = True
    scene.render.resolution_x, scene.render.resolution_y = 600,396
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = 'PNG'
    scene.render.filepath = str(folder/f'{name}-view.png')
    scene.world = bpy.data.worlds.new('Grey')
    scene.world.color = (.16,.16,.16)
    scene.view_settings.view_transform = 'Standard'
    scene.view_settings.exposure = .32
    direction = {
        'reel_recorder':(.24,.21,1), 'forge_pull':(.33,.55,1), 'woven_cloth':(.33,.72,1),
        'oilcan':(.25,.35,1), 'battery':(.26,.36,1), 'knife':(.18,.52,1),
        'club':(.38,.09,1), 'flaregun':(1,.27,.46), 'room_set':(-.17,.48,1),
        'wet_packet_open':(.48,.77,.57)
    }.get(name,(.09,1,.33))
    eye = xyz(direction).normalized()
    rotation = (-eye).to_track_quat('-Z','Y')
    if name=='club':
        from mathutils import Quaternion
        rotation = rotation @ Quaternion(Z,1.16)
    coords = [rotation.inverted() @ (o.matrix_world @ v.co)
              for o in scene.objects if o.type=='MESH' for v in o.data.vertices]
    lo,hi = [Vector([f(axis) for axis in zip(*coords)]) for f in (min,max)]
    size = max((hi-lo).x,(hi-lo).y*600/396)*1.13
    target = rotation @ ((lo+hi)*.5)
    if name=='room_set':
        size,target = .94,xyz((-207,882,-236))
    bpy.ops.object.camera_add(location=target+eye*size*1.5)
    camera = bpy.context.object
    camera.rotation_euler = rotation.to_euler()
    camera.data.type = 'ORTHO'
    camera.data.ortho_scale = size
    camera.data.clip_start = .001
    scene.camera = camera
    for source,power in [((-.6,.8,1),3.2),((.8,.3,-.6),2)]:
        bpy.ops.object.light_add(type='SUN')
        sun = bpy.context.object
        sun.rotation_euler = (rotation @ (-Vector(source)).to_track_quat('-Z','Y')).to_euler()
        sun.data.energy = power
        sun.data.angle = .28
    if name=='room_set':
        bpy.ops.object.light_add(type='AREA',location=xyz((-260,1300,200)))
        lamp = bpy.context.object
        lamp.rotation_euler = (target-lamp.location).to_track_quat('-Z','Y').to_euler()
        lamp.data.energy = 7
        lamp.data.size = .6
    bpy.ops.render.render(write_still=True)


def main(folder):
    for d in ('masters','exports'):
        (HERE/d).mkdir(exist_ok=True)
    def pillow(action):
        subprocess.run(['python',__file__,'--pillow',str(folder),action],check=True)
    for path in (ASSETS/'ch1_p00').glob('*.glb'):
        if path.stem!='room_set':
            load(path)
            image, = [im for im in bpy.data.images if im.packed_file]
            (folder/f'{path.stem}.png').write_bytes(image.packed_file.data)
    pillow('paint')
    for name,path in SOURCES.items():
        before = load(path)
        initial = triangles()
        if path.parent.name=='ch1_p00' and name!='room_set':
            original, = [im for im in bpy.data.images if im.packed_file]
            painted = bpy.data.images.load(str(folder/f'{name}.png'))
            painted.pack()
            original.user_remap(painted)
            bpy.data.images.remove(original)
        if 'cassette' in name:
            tape(name,folder)
        elif name in ('oilcan','battery'):
            small_can(name,folder)
        elif name.startswith('wet_packet') or name=='woven_cloth':
            fabric(name)
        else:
            {'reel_recorder':recorder,'room_set':room,'owner_mark':plaque,'forge_pull':pull,
             'club':club,'knife':knife,'flaregun':flare}[name]()
        out = HERE/'exports'/path.name
        bpy.context.view_layer.update()
        bpy.ops.wm.save_as_mainfile(filepath=str(HERE/f'masters/{name}.blend'))
        bpy.ops.export_scene.gltf(filepath=str(out),export_format='GLB',export_yup=True,export_extras=True)
        after = load(out)
        for node,(matrix,parent) in before.items():
            new,owner = after[node]
            assert owner==parent and max(abs(x) for row in matrix-new for x in row)<1e-5, (name,node)
        print('CHECK',name,len(before),'nodes',initial,'->',triangles(),'tris',flush=True)
        render(name,folder)
    pillow('sheet')


if __name__=="__main__":
    with TemporaryDirectory(dir=HERE) as directory:
        main(Path(directory))
