"""Architectural paint and carpentry. Run from repository root; see TTD.md."""
import json
import math
from pathlib import Path
import struct
import subprocess
import sys
from tempfile import TemporaryDirectory

HERE = Path(__file__).resolve().parent
ASSETS = HERE.parents[1] / 'assets'
PROPS = ASSETS / 'models/props'
SOURCES = [ASSETS / 'ch1_mali/mali_house.glb', *sorted((ASSETS / 'models/districts').glob('*.glb')),
           *sorted(PROPS.glob('house_v*.glb')), *(PROPS / (n+'.glb') for n in
           ('stilt_house','pump_house','school','spirit_house','temple','loudspeaker_tower'))]


def sheet(directory):
    from PIL import Image, ImageDraw, ImageFont
    board = Image.new('RGB', (1800, 5*484), '#253332')
    pen = ImageDraw.Draw(board)
    font = ImageFont.truetype('arial.ttf', 22)
    shots = [p.stem for p in SOURCES] + ['mali_shopfront','market_aisle']
    for i, name in enumerate(shots):
        tile = Image.open(directory / (name+'.png')).convert('RGBA')
        x, y = i%3*600, i//3*484
        pen.rectangle((x+4,y+4,x+596,y+436),fill='#999791')
        board.paste(tile, (x+4,y+4), tile)
        pen.text((x+16,y+444), f'{i+1:02}   {name.replace("_", " ").upper()}', font=font, fill='#e0cba0')
    board.save(HERE/'preview.png')


if '--sheet' in sys.argv:
    sheet(Path(sys.argv[-1]))
    sys.exit()

import bpy
from mathutils import Matrix, Vector

INK, TEAL, OXIDE, GOLD, PAPER = '172627','316360','9c4831','d79841','e0cba0'
WET, TEAK, END, RUST, ZINC, EDGE = '303933','653b28','ad7346','71372b','516a69','a4b6aa'
SIDES = (-1, 1)


class Detail:
    def __init__(self):
        self.points, self.faces, self.paint = [], [], []
        self.frame = Matrix.Identity(4)

    def solid(self, points, faces, color):
        start = len(self.points)
        self.points.extend(self.frame @ Vector(p) for p in points)
        self.faces.extend(tuple(start+i for i in face) for face in faces)
        self.paint.extend([color]*len(faces))

    def finish(self):
        mesh = bpy.data.meshes.new('Hand painted repairs')
        mesh.from_pydata(self.points, [], self.faces)
        mesh.update()
        obj = bpy.data.objects.new('October joinery and wear',mesh)
        bpy.context.scene.collection.objects.link(obj)
        attr = mesh.color_attributes.new(name='Paint', type='BYTE_COLOR', domain='CORNER')
        for poly,code in zip(mesh.polygons,self.paint):
            tint = .83 + .17*poly.normal.z
            rgba = [tint*c/255 for c in bytes.fromhex(code)] + [1]
            for i in poly.loop_indices:
                attr.data[i].color_srgb = rgba
        mat = bpy.data.materials.new('Riverbank | painted salvage')
        nodes = mat.node_tree.nodes
        color = nodes.new('ShaderNodeVertexColor')
        color.layer_name = 'Paint'
        bsdf = nodes.get('Principled BSDF')
        bsdf.inputs['Roughness'].default_value = .84
        mat.node_tree.links.new(color.outputs['Color'],bsdf.inputs['Base Color'])
        mesh.materials.append(mat)
        return obj


CUBE = [(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]


def box(x,y,z,w,d,h,c,rx=0):
    rot = Matrix.Rotation(rx,3,'X')
    art.solid([Vector((x,y,z))+rot@Vector((a*w/2,b*d/2,k*h/2)) for k in SIDES
               for a,b in [(-1,-1),(1,-1),(1,1),(-1,1)]], CUBE, c)


def rod(a,b,r,c,n=5,end=None):
    a,b = Vector(a),Vector(b)
    rot = (b-a).to_track_quat('Z','Y')
    circle = [rot @ Vector((math.cos(i*math.tau/n),math.sin(i*math.tau/n),0)) for i in range(n)]
    pts = [a+r*v for v in circle]+[b+(r if end is None else end)*v for v in circle]
    faces = [tuple(reversed(range(n))),tuple(range(n,2*n))]
    faces += [(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]
    art.solid(pts,faces,c)


def cable(a,b,sag,r=.014,c=INK):
    p=Vector(a)
    for i in range(1,9):
        t=i/8
        q=Vector(a).lerp(Vector(b),t)-Vector((0,0,4*t*(1-t)*sag))
        rod(p,q,r,c,4)
        p=q


def tide(x,y,w,d,bottom=.16,top=.67):
    box(x,y,(bottom+top)/2,w+.007,d+.007,top-bottom,WET)
    box(x,y,top-.035,w+.012,d+.012,.055,TEAL)
    for i,h in enumerate((.025,.052,.018,.031,.075)):
        box(x+w*(i-2)/5,y,top+h/2-.012,w*.2,d+.009,h,'71734f')


def witness(x,y,side):
    # Same high-water scratch and ochre notch on shop and pump jambs.
    for i in range(5):
        box(x,y,.47+i*.05,.09 if i%2==0 else .05,.008,.012,PAPER)
    box(x,y+.005*side,.67,.11,.008,.025,GOLD)
    rod((x-.04,y,.73),(x+.04,y,.685),.01,OXIDE,4)


def gutter(half,y,z,outlet,side):
    # Bowed zinc trough and riveted lip, turning down at a support.
    for i in range(8):
        a,b = half*(i/4-1),half*((i+1)/4-1)
        za,zb = [z-.064*(1-(x/half)**2) for x in (a,b)]
        rod((a,y,za),(b,y,zb),.076,ZINC if i!=5 else RUST,6)
        rod((a,y+side*.062,za+.035),(b,y+side*.062,zb+.035),.014,EDGE,4)
        box(a+.04,y,za,.045,.17,.147,INK)
    rod((outlet,y,z),(outlet,y,z-.32),.059,ZINC,7)
    rod((outlet,y,z-.32),(outlet,y+side*.09,z-.41),.06,ZINC,7)
    rod((outlet,y+side*.09,z-.41),(outlet,y+side*.1,z-.42),.052,INK,7)


def roof(half,run,eave,rise,count,patch,side=1,state=0):
    # Folded standing seams with alternating light and shadow faces.
    for i in range(1,count):
        x = half*(2*i/count-1)
        a,b = (x,0,eave+rise+.031),(x,side*run,eave+.031)
        rod(a,b,.027,RUST if i%7==0 else ZINC,4)
    angle=-side*math.atan2(rise,run)
    fraction,width,length,paint=[(.72,.73,.87,OXIDE),(.54,1.15,.68,TEAL),(.81,.49,.51,RUST),(.63,.92,1.23,ZINC),(.57,.64,.74,END)][state]
    y=side*run*fraction
    z=eave+rise*(1-fraction)+.064
    box(patch,y,z,width,length,.027,paint,angle)
    n=int(width/.266)
    for i in range(-n,n+1):
        x=patch+i*.133
        box(x,y,z+.018,.031,length+.01,.027,EDGE if i==-1 else RUST,angle)
        for s in SIDES:
            box(x,y+s*(length/2-.085)*math.cos(angle),z+.037+s*(length/2-.085)*math.sin(angle),.04,.036,.02,EDGE,angle)


def house(i):
    w,d,h,rise,overhang=[(4.8,4,1.9,1.75,.7),(5.3,4.4,2.05,1.55,.85),
                         (4.2,3.6,1.8,1.9,.6),(5,4.1,1.9,1.65,.75),(4.8,4,1.9,1.75,.7)][i]
    half,run,z=w/2+overhang,d/2+overhang,1.7+h
    roof(half,run,z,rise,18,[-1.5,2,-.72,1.1,1.88][i],state=i)
    gutter(half,run+.016,z-.055,(1 if i%2 else -1)*w/2,1)
    for s in SIDES:
        for j in (-1,0,1):
            x,y=s*(w/2-.35),j*(d/2-.35)
            tide(x,y,.15,.15)
            rod((x,y,.94),(x-s*.59,y,1.65),.078,END,4)
            box(x,y,1.48,.186,.186,.067,INK)
        x=s*w/2
        rod((x,d/2,2.79),(x,run-.04,z-.09),.08,END,4)
        box(x,d/2+.069,2.8,.146,.047,.235,TEAK)
        rod((x,d/2+.09,2.8),(x,d/2+.113,2.8),.032,GOLD,6)
        box(x,run-.05,z-.09,.16,.3,.15,TEAK)
        box(x,run+.104,z-.09,.116,.014,.11,END)
        for k in SIDES:
            rod((s*half,0,z+rise-.05),(s*half,k*run,z-.045),.083,TEAK,4)
            rod((s*half,0,z+rise),(s*half,k*run,z+.007),.028,END,4)
    cable((-w/2,d/2+.055,z-.06),(w/2,d/2+.055,z-.06),.16+.055*i)
    if i in (1,3):
        meter(-w/2,d/2+.106,2.39,1)
        rod((-w/2,d/2+.105,2.61),(-w/2,d/2+.055,z-.06),.016,INK)
    if i==1:
        for y in (-.6,.9):
            box(-4.05,y,2.336,.09,.09,.49,TEAK)
            box(-4.05,y,2.105,.116,.116,.091,TEAL)
            rod((-4.05,y,2.17),(-3.64,y,2.556),.052,END,4)
        box(-4.05,.15,2.535,.128,2.43,.105,TEAK)
    if i in (2,4):
        # Woven sun screen hung under a single bay.
        for k in range(7 if i==2 else 4):
            box(-1.08,run-.112,z-.147-k*.066,1.42,.04,.058,END if k%3 else TEAK)
        for x in (-1.68,-.48):
            box(x,run-.089,z-.26 if i==2 else z-.18,.026,.018,.56 if i==2 else .39,INK)


def meter(x,y,z,s):
    box(x,y,z,.286,.135,.419,TEAL)
    box(x,y+s*.068,z,.24,.021,.37,ZINC)
    box(x,y,z+.225,.338,.196,.036,RUST)
    for depth,r,c in [(.078,.099,INK),(.094,.074,PAPER)]:
        rod((x,y+s*depth,z+.044),(x,y+s*(depth+.02),z+.044),r,c,10)
    rod((x,y+s*.118,z+.044),(x+.046,y+s*.118,z+.066),.009,OXIDE,4)
    for i in range(3):
        box(x,y+s*.085,z-.087-i*.03,.14,.012,.012,INK)


def mali():
    gutter(2.79,1.887,2.49,-2.48,1)
    for s in SIDES:
        rod((s*3.09,.425,5.747),(0,.425,7.333),.105,TEAK,4)
        rod((s*3.09,.5,5.775),(0,.5,7.36),.032,END,4)
        for j in range(17):
            y=.19-j*.553
            rod((0,y,7.396),(s*3.09,y,5.822),.027,ZINC,4)
        rod((s*2.61,-.01,2.05),(s*2.48,1.16,2.605),.075,END,4)
        box(s*2.61,.026,2.09,.214,.125,.298,TEAK)
        rod((s*2.61,.075,2.09),(s*2.61,.12,2.09),.036,GOLD)
    for x in (-1.13,.89):
        tide(x,.045,.12,.16,0)
    witness(.89,.137,1)
    meter(2.59,.092,1.41,1)
    rod((2.59,.077,1.61),(2.59,.077,3.66),.023,INK)
    cable((2.59,.077,3.66),(-2.61,.077,3.52),.43)
    # Counter tins, taper-neck fish sauce, folded packets. Painted price strokes.
    for i,x in enumerate((-1.99,-1.8,-1.61,-1.42,-1.23,-1.04)):
        y=-3.21 if i<3 else -3.54
        h=(.16,.24,.19)[i%3]
        c=(TEAL,RUST,OXIDE)[i%3]
        if i%3==2:
            box(x,y,.97+h/2,.137,.091,h,c)
            box(x,y,.979+h,.15,.042,.023,GOLD)
        else:
            rod((x,y,.97),(x,y,.97+h),.071,c,8)
            rod((x,y,.97+h),(x,y,.98+h+.066*(i%3)),.073,EDGE if not i%3 else c,8,.071 if not i%3 else .034)
            if i%3:
                box(x,y,1.063+h,.062,.062,.036,GOLD)
        box(x,y+.07,1.056,.109,.009,.069,PAPER)
        for j in range(3):
            rod((x-.039+j*.028,y+.077,1.036),(x-.023+j*.028,y+.077,1.069+.006*(j%2)),.006,c,4)
    for j in range(6):
        y=-4.47-j*.26
        box(-2.077,y,.37,.01,.17,.078,PAPER)
        box(-2.069,y,.381,.008,.105,.018,TEAL if j%2 else OXIDE)


def booth():
    gutter(1.36,-1.014,2.49,1.075,-1)
    for s in SIDES:
        x=s*1.075
        tide(x,-.67,.13,.13,.38)
        rod((x,-.71,1.94),(s*.68,-.71,2.41),.053,END,4)
        rod((x,-.733,1.94),(x,-.76,1.94),.03,GOLD)
        for i in range(3):
            box(x,-.67,1.74+i*.04,.144,.144,.023,TEAL)
    cable((-1.075,-.753,2.43),(1.075,-.753,2.36),.125)
    box(0,-.89,1.327,2.34,.026,.071,TEAK)
    for x,w in [(-.66,.25),(-.27,.21),(.02,.298),(.28,.093),(.72,.26)]:
        box(x,-.904,1.345,w,.009,.018,END)
    box(-.68,-.715,1.39,.39,.245,.03,TEAL)
    for i in range(3):
        box(-.79+i*.11,-.715,1.412,.09,.178,.02,PAPER if i!=1 else GOLD)
        box(-.79+i*.11,-.756,1.425,.083,.019,.009,OXIDE)


def market():
    bays=[('Dech_Catfish',2.04,-.625,2.6),('Mali_Groceries',2.1,-1.18,3.04),
          ('Noi_GardenProduce',1.84,-.82,2.33),('ChangRat_RadioRepair',1.61,-1.065,2.6),
          ('LungPiak_BoatNoodles',1.64,.94,2.64),('Somphon_Basketry',1.54,-.71,2.35)]
    for i,(name,w,y,z) in enumerate(bays):
        art.frame=bpy.data.objects[name].matrix_world.copy()
        # Hand-stitched tears on the measured leading edges, clear of shop lettering.
        if i in (0,2):
            for x,edge,height in ([(1.44,-1.286,2.166),(-.48,-1.286,2.252)] if i==0 else [(-1.25,-1.166,2.205)]):
                box(x,edge,height,.247,.015,.095,OXIDE if i==0 else TEAL)
                for stitch in (-.09,-.04,.01,.06):
                    rod((x+stitch,edge-.009,height-.024),(x+stitch+.024,edge-.009,height+.02),.006,PAPER,4)
        if i==3:
            gutter(1.61,-1.493,2.664,-1.412,-1)
        sag=(.13,.19,.08,.23,.17,.11)[i]
        cable((-w,y,z),(w,y,z),sag)
        if i in (0,2,5):
            for j in range(12):
                t=(j+.5)/12
                x=(2*t-1)*w
                h=.115+sag*(1+math.sin(7*t))*.31
                c=[TEAL,GOLD,RUST][i%3] if j%3 else END
                box(x,y-.018,z-4*t*(1-t)*sag-h/2,w/6+.006,.035,h,c)
        for s in SIDES:
            box(s*w,y,z-.04,.148,.146,.05,INK)
        x=w*.53
        drop=z-.71*sag
        rod((x,y,drop),(x,y,drop-.146),.012,INK)
        rod((x,y,drop-.146),(x,y,drop-.215),.039,TEAL,7,.141)
        rod((x,y,drop-.215),(x,y,drop-.279),.055,PAPER,6,.035)


def pump():
    for i in range(-9,10):
        x=i*.17
        rod((x,-1.445,2.442),(x,1.445,2.644),.026,ZINC if i%4 else RUST,4)
    gutter(1.63,-1.46,2.363,1.27,-1)
    for s in SIDES:
        tide(s*.95,-1.1,.74,.12,.202)
        tide(s*1.3,0,.12,2.19,.2,.662)
        box(s*.573,-1.122,1.31,.066,.142,2.19,TEAL)
        for j in range(3):
            box(s*.574,-1.2,.48+j*.65,.089,.029,.082,ZINC)
        for j in range(5):
            x=s*(.64+j*.15)
            h=.12+.31*math.sin(j*7)**2
            box(x,-1.166,2.39-h/2,.028,.009,h,RUST)
    for s in SIDES:
        for y in (-.94,-.39,.16,.71):
            box(1.369*s,y,1.326,.027,.047,2.13,RUST)
        box(1.379*s,.39,1.49,.031,.638,.81,ZINC)
        for j in range(5):
            box(1.404*s,.133+j*.127,1.49,.026,.033,.765,TEAL)
    witness(-.75,-1.176,-1)
    meter(.94,-1.232,1.49,-1)
    rod((.94,-1.219,1.7),(.94,-1.219,2.34),.023,INK)
    cable((.94,-1.219,2.34),(-1.29,-1.175,2.31),.17)
    box(-.924,-1.19,1.51,.435,.035,.476,ZINC)
    for i in range(5):
        box(-.924,-1.216,1.354+i*.081,.38,.083,.046,TEAL,.35)


def school():
    roof(5.3,3.316,3.716,1.608,36,-3.79,-1,1)
    gutter(5.28,-3.34,3.656,4.48,-1)
    for x in (-3.4,-1.8,1.8,3.4):
        box(x,-2.64,1.756,1.084,.246,.078,TEAL)
        for s in SIDES:
            box(x+.483*s,-2.555,2.36,.068,.076,1.2,TEAK)
        for j in range(3):
            box(x,-2.615,3.064+j*.088,1.055,.116,.063,TEAL,.32)
    for s in SIDES:
        for x in (.82,2.46,4.1):
            tide(x*s,-2.1,.2,.2,.015)
            rod((x*s,-2.52,3.03),(x*s,-3.26,3.626),.066,TEAK,4)
        box(s*.784,-2.576,1.973,.114,.12,1.93,TEAL)
        for j in range(9):
            box(4.51*s,0,3.869+j*.165,.061,5.17-j*.55,.163,END if j%3==0 else TEAK)
        for j in SIDES:
            rod((4.559*s,0,5.29),(4.559*s,j*3.035,3.755),.071,TEAL,4)
    box(0,-2.641,2.947,1.874,.223,.121,TEAK)
    for s in SIDES:
        rod((-5.7,-4,2.85+s*.124),(-5.535,-4,2.85+s*.094),.009,PAPER,4)
        box(-5.37,-4,2.85+s*.055,.35,.021,.0367,PAPER)
    box(-5.37,-4,2.85,.35,.022,.0734,'25345a')


def spire(x,y,z,scale):
    # Curved flame profile in three facets, with a dark root and gold tip.
    p=Vector((x,y,z))
    for a,b,r,t in [(.068,.128,.06,.05),(.03,.167,.05,.033),(-.043,.163,.033,.004)]:
        q=p+scale*Vector((a*math.copysign(1,x),0,b))
        rod(p,q,r*scale,GOLD,5,t*scale)
        p=q


def temple():
    for w,d,z,rise in [(2.8,3.737,3.755,1.11),(1.35,1.919,4.812,.96)]:
        for s in SIDES:
            y=s*d
            box(0,y,z-.032,2*w,.11,.176,RUST)
            box(0,y+s*.061,z-.082,2*w,.029,.042,GOLD)
            for j in SIDES:
                rod((j*w,0,z+rise),(j*w,y,z),.092,RUST,4)
                rod((j*w,0,z+rise+.069),(j*w,y,z+.069),.038,GOLD,5)
                spire(j*w,y,z,1.07)
            for i in range(-8,9):
                x=i*w/9
                rod((x,0,z+rise+.027),(x,y,z+.027),.039,OXIDE if i%3 else RUST,6)
    for s in SIDES:
        # Existing window faces were buried inside the plaster.
        for y in (1.4,-.2,-1.8):
            box(s*2.185,y,2.13,.06,.624,1.435,RUST)
            box(s*2.219,y,2.13,.018,.497,1.28,INK)
            for j in SIDES:
                box(s*2.24,y+j*.262,2.13,.041,.032,1.316,GOLD)
                box(s*2.232,y,2.13+j*.682,.108,.724,.066,GOLD)
                rod((s*2.219,y+j*.38,2.846),(s*2.219,y,3.095),.061,OXIDE,4)
        box(s*2.184,0,.57,.044,6,.27,WET)
        box(s*2.19,0,.718,.04,6,.042,TEAL)
        x=.724*s
        box(x,-3.097,1.62,.146,.118,2.4,RUST)
        for z,w in [(.48,.225),(.61,.196),(2.646,.179),(2.75,.235)]:
            box(x,-3.1,z,w,.15,.069,GOLD)
        rod((x*1.33,-3.135,2.809),(0,-3.135,3.477),.092,OXIDE,4)
        rod((x*1.33,-3.18,2.867),(0,-3.18,3.535),.028,GOLD,5)
        spire(x*1.33,-3.135,2.86,.72)
        for j in range(3):
            box(s*1.51,-3.084,.51+j*.085,1.239,.042,.075,[TEAL,WET,'857860'][j])
    box(0,-3.11,2.822,1.92,.178,.112,GOLD)
    rod((0,-3.061,3.063),(0,-3.193,3.063),.152,GOLD,8,.05)


def shrine():
    tide(0,0,.13,.13,.412)
    # Bridge the undersized plinth and both stepped gables to the outer trim.
    box(0,0,1.423,.899,.899,.061,RUST)
    box(0,0,1.391,.832,.832,.027,GOLD)
    box(0,0,1.469,.364,.364,.034,TEAK)
    box(0,0,1.847,.89,.479,.035,RUST)
    box(0,0,2.016,.439,.194,.056,RUST)
    for w,d,z,rise in [(.428,.219,1.858,.162),(.208,.102,2.034,.145)]:
        box(0,0,z+rise,2*w,.042,.031,OXIDE)
        for s in SIDES:
            box(0,s*d/2,z+rise/2,2*w,math.hypot(d,rise),.021,OXIDE,-s*math.atan2(rise,d))
            for j in SIDES:
                rod((w*j,0,z+rise),(w*j,s*d,z),.019,GOLD,4)
    for s in SIDES:
        for j in SIDES:
            box(s*.386,j*.193,1.647,.042,.042,.389,OXIDE)
            box(s*.386,j*.193,1.79,.06,.06,.062,GOLD)
    for z,w,c in [(.43,.17,OXIDE),(.48,.155,GOLD),(1.15,.15,OXIDE),(1.203,.18,GOLD),(1.258,.211,RUST)]:
        box(0,0,z,w,w,.045,c)
    for s in SIDES:
        for j in SIDES:
            spire(.21*s,.201*j,1.887,.28)
            rod((.22*s,.201*j,1.88),(.22*s,.058*j,1.996),.013,GOLD,4)
        box(0,.203*s,1.881,.45,.032,.039,RUST)
        box(.084*s,-.184,1.657,.02,.025,.304,GOLD)
    for i in range(13):
        t=i/12
        x=t*.38-.19
        z=1.916-.129*math.sin(math.pi*t)
        rod((x,-.208,z),(x,-.245,z),.022,GOLD if i%3 else PAPER,6,.016)
    for i in range(3):
        x=-.21+i*.024
        rod((x,-.3,1.455),(x,-.3,1.627+i*.018),.005,OXIDE,5)
    rod((-.185,-.3,1.455),(-.185,-.3,1.526),.04,TEAL,8,.052)


def tower():
    for s in SIDES:
        for j in SIDES:
            x,y=.3*s,.3*j
            tide(x,y,.05,.05,.014)
            box(x,y,.065,.145,.145,.13,ZINC)
            for k in range(1,7):
                box(x,y,k,.082,.082,.099,RUST if k%3 else GOLD)
    for i in range(11):
        z=.521+i*.52
        rod((-.3,-.32,z),(.3,-.32,z),.023,ZINC,5)
    meter(.302,-.386,1.594,-1)
    rod((.301,-.365,1.81),(.301,-.365,6.26),.028,INK)
    cable((.301,-.365,6.26),(0,-.406,6.1),.418,.021)
    cable((0,-.406,6.18),(-.3,-.302,6.98),.23,.022)
    for i in range(4):
        x,y=.35*math.sin(math.pi*i/2),.35*math.cos(math.pi*i/2)
        rod((x,y,7.456),(x,y,7.493),.198,OXIDE,10,.213)
        rod((x,y,7.514),(x,y,7.522),.201,INK,10)
        rod((x,y,7.52),(x,y,7.536),.073,ZINC,7,.045)


BUILDERS={'mali_house':mali,'market_walk':market,'landing_booth':booth,'stilt_house':lambda:house(4),
          'school':school,'temple':temple,'pump_house':pump,'spirit_house':shrine,'loudspeaker_tower':tower}


def read_glb(path):
    data=path.read_bytes()
    size=struct.unpack_from('<I',data,12)[0]
    return json.loads(data[20:20+size]),data[28+size:]


def append_detail(source,detail,destination):
    # Keep original material/image data and duplicate marker names byte-for-byte in the BIN and intact in JSON.
    base,raw=read_glb(source)
    add,extra=read_glb(detail)
    assert len(add['nodes'])==len(add['meshes'])==len(add['materials'])==1
    assert not add.get('textures') and len(raw)%4==0
    for view in add['bufferViews']:
        view['byteOffset']=view.get('byteOffset',0)+len(raw)
    for acc in add['accessors']:
        acc['bufferView']+=len(base['bufferViews'])
    for p in add['meshes'][0]['primitives']:
        assert 'COLOR_0' in p['attributes'] and 'NORMAL' in p['attributes']
        p['indices']+=len(base['accessors'])
        p['material']+=len(base['materials'])
        for name in p['attributes']:
            p['attributes'][name]+=len(base['accessors'])
    add['nodes'][0]['mesh']=len(base['meshes'])
    base['scenes'][base.get('scene',0)]['nodes'].append(len(base['nodes']))
    for key in ('nodes','meshes','materials','accessors','bufferViews'):
        base[key].extend(add[key])
    binary=raw+extra
    base['buffers'][0]['byteLength']=len(binary)
    text=json.dumps(base,separators=(',',':')).encode()
    text+=b' '*(-len(text)%4)
    header=struct.pack('<4sIII4s',b'glTF',2,28+len(binary)+len(text),len(text),b'JSON')
    destination.write_bytes(header+text+struct.pack('<I4s',len(binary),b'BIN\0')+binary)
    check,payload=read_glb(destination)
    original,_=read_glb(source)
    assert payload.startswith(raw) and check['nodes'][:-1]==original['nodes']


def load(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(path))
    return {o.name:o.matrix_world.copy() for o in bpy.context.scene.objects}


def render(name,folder):
    scene=bpy.context.scene
    scene.render.engine='CYCLES'
    scene.cycles.device='CPU'
    scene.cycles.samples=2
    scene.cycles.max_bounces=2
    scene.cycles.use_denoising=True
    scene.render.resolution_x,scene.render.resolution_y=592,432
    scene.render.resolution_percentage=100
    scene.render.film_transparent=True
    scene.world=bpy.data.worlds.new('Overcast')
    scene.world.node_tree.nodes.get('Background').inputs['Color'].default_value=(.59,.69,.78,1)
    if name=='mali_house':
        for position,watts in [((-.38,-2.86,2.51),96),((0,1.18,2.14),61)]:
            bpy.ops.object.light_add(type='POINT',location=position)
            light=bpy.context.object.data
            light.color=(1,.69,.34)
            light.shadow_soft_size=.53
            light.energy=watts
    scene.view_settings.view_transform='AgX'
    scene.view_settings.look='AgX - Medium High Contrast'
    front=1 if name.startswith('house_v') or name in ('mali_house','stilt_house') else -1
    bpy.ops.object.light_add(type='SUN')
    sun=bpy.context.object
    sun.data.energy=1.96
    sun.data.angle=.23
    sun.rotation_euler=Vector((.55,-front*.63,-1)).to_track_quat('-Z','Y').to_euler()
    bpy.ops.object.camera_add()
    cam=scene.camera=bpy.context.object
    cam.data.type='ORTHO'
    direction=Vector((.47,front,.365))
    if name=='market_walk':
        direction=Vector((.19,-1,1.14))
    if name=='mali_house':
        direction=Vector((-.36,1,.265))
    rot=(-direction).to_track_quat('-Z','Y')
    cam.rotation_euler=rot.to_euler()
    points=[rot.inverted()@(o.matrix_world@v.co) for o in scene.objects if o.type=='MESH' for v in o.data.vertices]
    axes=list(zip(*points))
    lo,hi=Vector(list(map(min,axes))),Vector(list(map(max,axes)))
    cam.location=rot@((hi+lo)/2+Vector((0,0,42)))
    cam.data.ortho_scale=max(hi.x-lo.x,(hi.y-lo.y)*592/432)*1.105
    print('CHECK',name,'world size',tuple(round(max(a)-min(a),3) for a in zip(*(rot@p for p in points))),flush=True)
    def shot(label):
        scene.render.filepath=str(folder/(label+'.png'))
        bpy.ops.render.render(write_still=True)
    shot(name)
    if name in ('mali_house','market_walk'):
        cam.data.type='PERSP'
        if name=='mali_house':
            cam.location=(.75,7.1,1.62)
            target=Vector((0,.12,1.935))
            cam.data.lens=33
        else:
            cam.location=(.3,-9.21,1.73)
            target=Vector((0,2,1.51))
            cam.data.lens=24
        cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler()
        shot('mali_shopfront' if name=='mali_house' else 'market_aisle')


def build(source,folder):
    global art
    name=source.stem
    original=load(source)
    art=Detail()
    if name.startswith('house_v'):
        house(int(name[-1]))
    else:
        BUILDERS[name]()
    obj=art.finish()
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(HERE/'masters'/(name+'.blend')),compress=True)
    detail=folder/'detail.glb'
    bpy.ops.export_scene.gltf(filepath=str(detail),use_selection=True,export_yup=True,export_format='GLB')
    candidate=HERE/'exports'/source.name
    append_detail(source,detail,candidate)
    expected=len(obj.data.loop_triangles)
    result=load(candidate)
    for key,matrix in original.items():
        assert all(abs(x-y)<.00001 for a,b in zip(matrix,result[key]) for x,y in zip(a,b)),key
    added=set(result)-set(original)
    assert len(added)==1
    geom=bpy.data.objects[added.pop()].data
    assert len(geom.loop_triangles)==expected and geom.color_attributes
    print('VERIFIED',name,len(original),'transforms, added',expected,'triangles',flush=True)
    render(name,folder)


for subdir in ('masters','exports'):
    (HERE/subdir).mkdir(exist_ok=True)
with TemporaryDirectory(dir=HERE) as tmp:
    for source in SOURCES:
        build(source,Path(tmp))
    subprocess.run(['python',str(Path(__file__).resolve()),'--sheet',tmp],check=True)
