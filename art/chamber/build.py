"""Pump chamber review assets. Blender Z up, -Y south, all lengths in metres."""
from math import cos, sin, tau, pi, exp
from pathlib import Path
from random import Random
from tempfile import TemporaryDirectory
import subprocess
import sys

HERE = Path(__file__).resolve().parent
INK, TEAL, RUST, GOLD, PAPER, WOOD, CUT, IRON, WALL, WET, SALT, LINEN, SACK, WAX, RED, BLACK = range(16)


def paint(path):
    """One embedded 1K sheet. Keep the grain and tide edge aligned with the UVs."""
    from PIL import Image, ImageDraw
    rng = Random(406)
    rand = rng.randrange
    atlas = Image.new('RGB', (1024, 1024))
    palette = ('172627', '316360', '9c4831', 'd79841', 'e0cba0', '785237', 'ac7a4c', '475451',
               '827d6c', '294d49', 'a0a18a', 'ae9980', '766451', 'f4d598', 'b54125', '151312')
    for i, color in enumerate(palette):
        tile = Image.new('RGB', (256, 256), '#'+color)
        pen = ImageDraw.Draw(tile, 'RGBA')
        if i in (WOOD, CUT):
            for j in range(65):
                y = rand(265)
                pen.line([(x, y+6*sin(x*.035+j*.1)) for x in range(0, 270, 12)],
                         (39, 21, 13, rand(30, 95)), rand(1, 4))
            for k in range(4):
                pen.ellipse((55+7*k, 100+4*k, 144-7*k, 132-4*k), outline=(42, 22, 17, 110), width=2)
            pen.line((0, 9, 180, 8, 236, 11), (255, 216, 147, 170), 5)
            pen.polygon([(0, 202), (76, 204), (122, 194), (66, 209), (0, 214)], (29, 26, 21, 185))
        if i in (LINEN, SACK, PAPER):
            for k in range(0, 256, 5):
                pen.line((k, 0, k+6, 255), (245, 216, 171, 40), 2)
                pen.line((0, k, 255, k-5), (60, 36, 21, 45), 1)
            for z in (14, 240):
                pen.line((0, z, 255, z-4), (99, 59, 39, 95), 3)
                for x in range(0, 256, 16):
                    pen.line((x, z, x+10, z-2), (255, 238, 191, 137), 2)
            pen.polygon([(0, 231), (54, 216), (101, 222), (156, 237), (255, 228), (255, 255), (0, 255)],
                        (66, 51, 23, 64))
        if i in (WALL, WET, SALT):
            for k in range(105):
                x, y = rand(256), rand(190)
                pen.polygon([(x, y), (x+rand(2, 22), y), (x+3, y+rand(14, 98))], (22, 48, 48, rand(9, 40)))
        if i in (TEAL, IRON, RUST, RED, GOLD):
            for k in range(36):
                x, y = rand(256), rand(256)
                r = rand(3, 20)
                pen.polygon([(x-r, y), (x, y-r*.4), (x+r, y+3), (x+6, y+r)],
                            (71, 32, 15, rand(35, 133)))
                pen.line((x-r, y+1, x, y-r*.4), (214, 135, 67, 124), 2)
            pen.line((8, 10, 221, 8), (247, 210, 145, 145), 4)
        for k in range(450):
            x, y = rand(256), rand(256)
            pen.line((x, y, x+rand(1, 6), y+1), (20, 18, 17, rand(10, 64)), rand(1, 4))
        atlas.paste(tile, ((i % 4)*256, (i//4)*256))
    atlas.save(path)


def sheet(folder):
    from PIL import Image, ImageDraw, ImageFont
    folder = Path(folder)
    out = Image.new('RGB', (1800, 1920), '#172627')
    draw = ImageDraw.Draw(out)
    title = ImageFont.truetype('arialbd.ttf', 29)
    sub = ImageFont.truetype('arial.ttf', 22)
    out.paste(Image.open(folder/'interior.png'), (0, 0))
    draw.text((32, 837), 'MONSOON   /   PUMP HOUSE     +     SERVICE CHAMBER', '#e0cba0', font=title)
    draw.text((1768, 839), 'OCT  2004      •      CUTAWAY     /     07 × 05 m', '#d79841', font=sub, anchor='ra')
    labels = ['01    SERVICE ROOM', '02    TIMBER RACK', '03    BOUND EFFECTS', '04    RECORDINGS',
              '05    VOTIVE WAX', '06    INTAKE RISER', '07    HANDWHEEL', '08    SEEP WATER']
    for i, label in enumerate(labels):
        x, y = i%4*450, 896+i//4*512
        out.paste(Image.open(folder/f'{i}.png'), (x, y))
        draw.text((x+20, y+457), label, '#e0cba0', font=sub)
    out.save(HERE/'preview.png')


if sys.argv[1:2] == ['--paint']:
    paint(sys.argv[2])
    raise SystemExit
if sys.argv[1:2] == ['--sheet']:
    sheet(sys.argv[2])
    raise SystemExit

import bpy
from mathutils import Vector, Matrix

V = Vector
Z = V((0, 0, 1))
SOUTH = V((0, -1, 0))
MARKS = {'chamber_valve': (3, -.8, 1), 'chamber_bundles': (0, 1.9, .9),
         'chamber_tapes': (-1.4, 1.7, .3), 'chamber_exit': (2.6, -2, .3)}
CANDLES = [(-2.2, 1.6, .02), (1.8, 1.9, .02), (2.6, -1.4, .02), (-2.9, -1.8, .02), (.4, 2.1, .79)]


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.context.scene.unit_settings.system = 'METRIC'
    return bpy.context.scene


def material(name, rough=.84, metal=0, color=None):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    p = nodes['Principled BSDF']
    p.inputs['Roughness'].default_value = rough
    p.inputs['Metallic'].default_value = metal
    if color:
        p.inputs['Base Color'].default_value = color
        p.inputs['Alpha'].default_value = color[3]
        if name == 'Wick ember':
            p.inputs['Emission Color'].default_value = color
            p.inputs['Emission Strength'].default_value = 5
        else:
            mat.surface_render_method = 'BLENDED'
    else:
        tex = nodes.new('ShaderNodeTexImage')
        tex.image = bpy.data.images['Pump dye']
        mat.node_tree.links.new(tex.outputs[0], p.inputs['Base Color'])
    return mat


def setup(atlas):
    reset()
    image = bpy.data.images.load(str(atlas))
    image.name = 'Pump dye'
    image.pack()
    material('Painted')
    material('Patina', .49, .38)
    material('Seep', .18, .5, (.028, .09, .09, .55))
    material('Wick ember', .6, 0, (1, .29, .034, 1))


def place(obj, parent, pos, angles):
    bpy.context.scene.collection.objects.link(obj)
    obj.parent = parent
    obj.location = pos
    obj.rotation_euler = angles
    return obj


def group(name, parent=None, pos=(0, 0, 0), angles=(0, 0, 0)):
    obj = bpy.data.objects.new(name, None)
    obj.empty_display_size = .06
    return place(obj, parent, pos, angles)


class Surface:
    """Batch solids by moving part, with face UVs inset into each painted swatch."""
    def __init__(self):
        self.points, self.faces, self.uv = [], [], []

    def face(self, pts, dye, uv=None):
        pts = list(pts)
        start = len(self.points)
        self.points.extend(pts)
        self.faces.append(list(range(start, len(self.points))))
        if uv is None:
            if len(pts) == 4:
                uv = [(0, 0), (1, 0), (1, 1), (0, 1)]
            else:
                uv = [(.5+.5*cos(tau*i/len(pts)), .5+.5*sin(tau*i/len(pts))) for i in range(len(pts))]
        self.uv.extend(((dye%4+.025+u*.95)/4, 1-(dye//4+.975-v*.95)/4) for u, v in uv)

    def join(self, a, b, dye, wrap=True):
        n = len(a)
        for j in range(n if wrap else n-1):
            k = (j+1)%n
            self.face([a[j], a[k], b[k], b[j]], dye[j%len(dye)] if isinstance(dye, tuple) else dye)

    def box(self, pos, size, dye, angle=0, bevel=0):
        x, y, z = (v/2 for v in size)
        r = min(bevel, x*.7, y*.7, z*.7)
        rot = Matrix.Rotation(angle, 3, 'Z')
        levels = [(-z, r), (r-z, 0), (z-r, 0), (z, r)] if r else [(-z, 0), (z, 0)]
        for i, (h, cut) in enumerate(levels):
            row = [V(pos)+rot@V((a*(x-cut), b*(y-cut), h)) for a, b in [(-1,-1), (1,-1), (1,1), (-1,1)]]
            if i:
                self.join(prev, row, CUT if dye == WOOD and i == 3 else dye)
            else:
                self.face(row[::-1], dye)
            prev = row
        self.face(row, dye)

    def rod(self, a, b, radius, dye, n=8, tip=None):
        a, b = V(a), V(b)
        axis = (b-a).normalized()
        x = axis.orthogonal().normalized()
        y = axis.cross(x)
        dirs = [cos(j*tau/n)*x+sin(j*tau/n)*y for j in range(n)]
        lo = [a+q*radius for q in dirs]
        hi = [b+q*(radius if tip is None else tip) for q in dirs]
        self.join(lo, hi, dye)
        self.face(lo[::-1], dye)
        self.face(hi, dye)

    def ring(self, pos, radius, width, dye, count=16, sides=6):
        for j in range(count+1):
            a = tau*j/count
            out = V((cos(a), sin(a), 0))
            row = [V(pos)+out*(radius+width*cos(tau*k/sides))+Z*width*sin(tau*k/sides) for k in range(sides)]
            if j:
                self.join(row, prev, dye[j%len(dye)] if isinstance(dye, tuple) else dye)
            prev = row

    def make(self, name, parent=None, pos=(0,0,0), rot=(0,0,0), mat='Painted'):
        m = bpy.data.meshes.new(name)
        m.from_pydata(self.points, [], self.faces)
        m.update()
        assert not m.validate(), name
        uv = m.uv_layers.new()
        for k, coord in enumerate(self.uv):
            uv.data[k].uv = coord
        m.materials.append(bpy.data.materials[mat])
        return place(bpy.data.objects.new(name, m), parent, pos, rot)


def concrete(parent, name, width, center, angle):
    wall = Surface()
    wall.box((0, .15, 1.5), (width, .3, 3.2), WALL)
    rng = Random(len(name))
    # Board-poured panels and tie holes. Salt dries above an older green tide.
    for i in range(width):
        x = -width/2+i+.5
        wall.box((x, -.008, 1.65), (.993, .016, 2.86), WALL, bevel=.006)
        for h in (1.16, 2.55):
            for dx in (-.34, .34):
                wall.rod((x+dx, -.016, h), (x+dx, -.021, h), .024, IRON, 7)
                wall.rod((x+dx, -.021, h), (x+dx, -.024, h), .014, INK, 7)
        for dx in (-.48, .11):
            t = rng.uniform(.15, .84)
            wall.face([(x+dx,-.019,2.95-t), (x+dx+.073,-.019,2.77),
                       (x+dx+.15,-.019,2.95), (x+dx-.018,-.019,2.95)], IRON)
    for h, dye, y in [(.58, SALT, -.024), (.526, WET, -.028), (.16, INK, -.032)]:
        for i in range(width*6+1):
            x = -width*.5+i/6
            top = (x, y, h+.023*sin(5*x)+rng.uniform(-.026,.026))
            if i:
                wall.face([(x-1/6,y,0), (x,y,0), top, prev], dye)
            prev = top
    for j in range(24):
        x = rng.uniform(-width/2+.07,width/2-.07)
        y = -.03
        z = .527+.023*sin(5*x)
        w = rng.uniform(.008,.056)
        wall.face([(x-w,y,z), (x,y,z-rng.uniform(.05,.28)), (x+w,y,z-.013)], TEAL)
    for j in range(8):
        x = rng.uniform(-width/2+.19,width/2-.19)
        z = rng.uniform(1.1,2.65)
        for k in range(4):
            dx = rng.uniform(-.05,.06)
            wall.face([(x,-.022,z),(x+dx,-.022,z-.112),(x+dx+.005,-.022,z-.112),(x+.008,-.022,z)], IRON)
            x += dx
            z -= .112
    for x in (-width/2+.34, width/2-.34):
        wall.box((x, -.062, 1.49), (.21, .123, 2.98), WALL, bevel=.014)
        wall.box((x, -.073, .27), (.218, .145, .54), WET, bevel=.008)
    wall.box((0, -.093, 2.825), (width, .18, .25), IRON, bevel=.021)
    wall.make(name, parent, center, (0,0,angle))


def room(parent, cut=False):
    base = Surface()
    base.box((0,0,-.16), (7,5,.28), INK)
    for j in range(5):
        for i in range(7):
            base.box((i-3,j-2,-.018), (.993,.992,.036), IRON if (i+j)%4 else WET, bevel=.005)
    base.make('Sump floor', parent)
    for x,y in ([(1,1)] if cut else [(1,1),(1,-1),(-1,1),(-1,-1)]):
        corners = Surface()
        corners.box((3.575*x,2.575*y,1.5),(.15,.15,3.2),WALL)
        corners.make('North east return' if x==y==1 else 'Removable corner',parent)
    concrete(parent, 'North pour', 7, (0,2.35,0), 0)
    concrete(parent, 'East pour', 5, (3.35,0,0), -pi/2)
    if not cut:
        concrete(parent, 'West pour', 5, (-3.35,0,0), pi/2)
        concrete(parent, 'South pour', 7, (0,-2.35,0), pi)
        roof = Surface()
        roof.box((0,0,3.1), (7,5,.3), IRON)
        roof.make('Roof slab', parent)
    # Old return line follows the north header and drops into the east riser.
    pipes = Surface()
    for z, r in [(2.51,.067), (2.66,.036)]:
        pipes.rod((-3.34,2.065,z), (3.15,2.065,z), r, TEAL, 12)
        pipes.rod((3.15,2.065,z), (3.15,-.8,z), r, RUST, 12)
        for x in (-2.85, -.92, 1.14, 2.91):
            pipes.rod((x-.045,2.065,z), (x+.045,2.065,z), r+.019, RUST, 12)
            pipes.box((x,2.213,z), (.05,.26,.055), IRON)
        pipes.rod((3.15,2.065,z-.093), (3.15,2.065,z+.092), r+.017, IRON, 12)
    pipes.make('Twin return and cleats', parent, mat='Patina')
    # Ceramic depth staff beside the valve. No game instructions or puzzle state.
    staff = Surface()
    staff.box((3.298,-.3,1.03), (.035,.132,2.06), PAPER)
    for j in range(20):
        staff.box((3.277,-.33 if j%5 else -.302,.05+j*.1), (.009,.063 if j%5 else .118,.022),
                  BLACK if j%5 else RED)
    staff.make('Tide gauge', parent)


def seep(parent):
    s = Surface()
    for i in range(33):
        x = -3.2+.2*i
        row = []
        for j in range(23):
            y = -2.2+.2*j
            d = ((x-1.67)**2+(y-1.38)**2)**.5
            row.append((x, y, .0018*sin(9*x+11*y)+.004*cos(22*d)*exp(-d)))
        if i:
            s.join(row, prev, TEAL, False)
        prev = row
    # The return line sweats at two collars. Keep the reflected rings with water.
    for x,y in [(-.92,2.065),(3.11,.34)]:
        for r in (.054,.097,.151,.232):
            for j in range(13):
                a = j*tau/12+.23
                if x>3:
                    a = pi/2+j*pi/12
                elif r>.13:
                    a = pi+j*pi/12
                row = [(x+q*cos(a),y+q*sin(a),z) for q,z in [(r-.016,.001),(r,.008),(r+.019,.001)]]
                if j:
                    s.join(prev,row,TEAL,False)
                prev=row
    s.make('Seep surface', parent, mat='Seep')


def riser(parent):
    s = Surface()
    s.rod((0,0,-1.5), (0,0,1.5), .09, TEAL, 16)
    for h in (-1.42,-.84,-.55,-.16,.78,1.37):
        s.rod((0,0,h-.052), (0,0,h+.052), .134, RUST, 14)
        s.rod((0,0,h-.009), (0,0,h+.009), .139, BLACK, 14)
        for j in range(6):
            p = V((.11*cos(j*pi/3), .11*sin(j*pi/3), h))
            s.rod(p-Z*.064, p+Z*.064, .014, IRON, 6)
    for z in (.39, -.98):
        s.box((.151,0,z), (.097,.072,.086), IRON)
        s.box((.185,0,z), (.023,.25,.144), RUST, bevel=.008)
        s.rod((0,0,z-.037), (0,0,z+.037), .11, GOLD, 12)
    for j in range(9):
        a = pi+j*pi/9
        def point(t, z):
            return (.092*cos(t), .092*sin(t), z)
        s.face([point(a+.09, .42+.24*sin(5*a)), point(a+.22,.725), point(a,.725)], RUST)
    s.rod((0,0,-.57), (0,0,-.13), .124, IRON, 12)
    for r, start, end, dye in [(.116,.015,.135,RUST),(.087,.135,.155,TEAL),(.036,.155,.191,GOLD)]:
        s.rod((0,-start,-.35), (0,-end,-.35), r, dye, 12)
    s.make('Corroded standpipe', parent, mat='Patina')


def wheel(parent):
    # Authored in its spindle's XY plane. +90° X maps the stem to south.
    s = Surface()
    s.ring((0,0,.197), .19, .03, (RED,RED,RED,RUST,RED,RED,RED,RED), 20, 8)
    for j in range(6):
        a = tau*j/6
        p = V((cos(a), sin(a), 0))
        s.rod(Z*.197+p*.034, Z*.197+p*.182, .018, RED, 6, .013)
        s.rod(Z*.197+p*.139, Z*.197+p*.161, .017, RUST, 6)
    s.rod((0,0,.164), (0,0,.223), .053, RED, 12)
    s.rod((0,0,.222), (0,0,.231), .038, INK, 10)
    s.rod((0,0,.23), (0,0,.247), .026, GOLD, 6)
    for j in range(4):
        a = .91+j*.084
        d = V((cos(a), sin(a), 0))
        s.rod(Z*.197+d*.19, Z*.197+d*.19+V((-d.y,d.x,0))*.017, .032, PAPER if j%2 else GOLD, 8)
    s.make('Six spoke casting', parent, mat='Patina')


def shelves(parent):
    wood, fittings = Surface(), Surface()
    for i in range(3):
        h = .75+.62*i
        for y in (-.14, .14):
            for x, w in [(-1.82,2.36), (.483,2.226), (2.304,1.392)]:
                wood.box((x,y,h), (w,.27,.06), WOOD, bevel=.006)
        for x in (-2.912, -.635, 1.602, 2.898):
            wood.box((x,-.025,h-.073), (.097,.503,.085), CUT, bevel=.007)
            wood.rod((x,.102,h-.405), (x,-.224,h-.088), .041, WOOD, 4)
            fittings.box((x,-.281,h-.032), (.064,.012,.116), IRON, bevel=.004)
            for z in (h,h-.062):
                fittings.rod((x,-.287,z), (x,-.301,z), .012, RUST, 6)
        # Old, mismatched filing tabs held with pairs of dark brads.
        for j in (1,3,6,8):
            x = -2.7+.62*j
            fittings.box((x,-.279,h), (.143,.009,.046), GOLD if j==3 else PAPER)
            for dx in (-.063,.063):
                fittings.rod((x+dx,-.284,h), (x+dx,-.289,h), .005, BLACK, 6)
    for x in (-2.912, -.635, 1.602, 2.898):
        wood.box((x,.115,1.148), (.117,.112,2.296), WOOD, bevel=.007)
        wood.box((x,.115,.252), (.124,.119,.505), WET, bevel=.005)
        fittings.box((x,.115,.081), (.161,.163,.162), IRON, bevel=.008)
        fittings.box((x,.115,.153), (.177,.176,.029), RUST)
    wood.make('Split planks and knees', parent)
    fittings.make('Clips and damp shoes', parent, mat='Patina')


def bundle(parent, variant=0, distant=False):
    s = Surface()
    dye = [LINEN, SACK, PAPER, TEAL][variant%4]
    # Flat base, cinched waist, folded flaps and gathered ears.
    outline = [(-.078,-.08),(.076,-.08),(.1,-.053),(.1,.059),
               (.073,.08),(-.08,.08),(-.1,.061),(-.1,-.058)]
    for k, (r,h) in enumerate([(.81,0), (1,.041), (.94,.065), (1,.095), (.83,.121), (.31,.14)]):
        row = [(x*r, y*r, h+(.004*sin(i*4+variant) if k>2 else 0)) for i,(x,y) in enumerate(outline)]
        if k:
            s.join(prev,row,dye)
        else:
            s.face(row[::-1], dye)
        prev = row
    s.face(row,dye)
    for sign in (-1,1):
        s.rod((0,0,.137), (sign*.045,sign*.013,.164), .012, dye, 4, .019)
        s.face([(0,-.006,.149), (sign*.094,-.046,.104), (sign*.072,.071,.118)], dye)
    for z, radius in [(.059,.96), (.067,.955)]:
        s.join([(x*radius,y*radius,z-.003) for x,y in outline],
               [(x*radius,y*radius,z+.003) for x,y in outline], BLACK)
    for axis in (0,1):
        for sign in (-1,1):
            def binding(r,h):
                return (sign*r*.1,0,h) if axis else (0,sign*r*.08,h)
            path = [binding(.9,.006),binding(1.013,.042),binding(.958,.067),
                    binding(1.02,.096),binding(.85,.124),binding(0,.148)]
            if distant:
                side = V((0,.0035,0)) if axis else V((.0035,0,0))
                for a,b in zip(path,path[1:]):
                    corners = [V(a)-side,V(a)+side,V(b)+side,V(b)-side]
                    s.face(corners if (axis and sign>0) or (not axis and sign<0) else corners[::-1],BLACK)
            else:
                for a,b in zip(path,path[1:]):
                    s.rod(a,b,.0034,BLACK,4)
    s.rod((-.009,0,.148), (.011,0,.153), .009, BLACK, 4 if distant else 6)
    if not distant:
        for sign in (-1,1):
            s.rod((sign*.009,-.014,.141), (sign*.006,.012,.156), .003, BLACK, 5)
            s.rod((sign*.006,.012,.156), (sign*.026,-.007,.16), .002, BLACK, 4)
            s.rod((sign*.026,-.007,.16), (sign*.049,-.018,.147), .002, BLACK, 4)
    if variant%5 != 4:
        # The name has bled off. Only a reinforcement eye and a ruled margin remain.
        s.rod((0,-.08,.067), (.023,-.088,.06), .002, BLACK, 4)
        s.face([(.01,-.092,.007),(.056,-.09,.014),(.042,-.086,.064),(.006,-.087,.058)], PAPER)
        s.face([(.009,-.093,.017),(.053,-.092,.024),(.052,-.092,.027),(.009,-.093,.02)], RUST)
        if not distant:
            s.rod((.023,-.087,.054), (.023,-.091,.054), .006, GOLD, 8)
            s.rod((.023,-.091,.054), (.023,-.092,.054), .003, BLACK, 6)
    return s.make('Knotted cloth', parent)


def cassette(parent, i):
    s = Surface()
    s.box((0,0,0), (.11,.07,.018), BLACK if i%3 else SACK, bevel=.002)
    s.box((0,.005,.00915), (.093,.045,.0003), PAPER)
    s.box((0,.021,.0094), (.092,.005,.0003), TEAL if i%2 else RUST)
    s.box((0,.001,.0094), (.064,.016,.0004), INK)
    s.box((0,.001,.0097), (.019,.01,.0004), WOOD)
    s.box((0,-.0351,0), (.081,.0005,.011), PAPER if i%3 else GOLD)
    for sign in (-1,1):
        x = sign*.023
        s.rod((x,.001,.0095), (x,.001,.01), .01, BLACK, 12)
        s.rod((x,.001,.01), (x,.001,.0103), .0076, PAPER, 10)
        s.rod((x,.001,.0103), (x,.001,.0106), .0049, INK, 6)
        s.rod((x,-.0355,0), (x,-.036,0), .004, BLACK, 8)
        for y in (-.029,.029):
            s.rod((sign*.049,y,.009), (sign*.049,y,.0094), .0022, IRON, 6)
    s.make('Ferric cassette', parent)


def crate(parent):
    s = Surface()
    for x in (-.186,.186):
        s.box((x,0,.019), (.034,.187,.038), WET, bevel=.002)
    for y in (-.063,0,.063):
        s.box((0,y,.044), (.432,.06,.014), WOOD, bevel=.002)
    for x in (-.211,.211):
        s.box((x,0,.058), (.02,.202,.079), CUT, bevel=.003)
        for y in (-.064,.064):
            s.rod((x,y,.096), (x,y,.099), .005, RUST, 6)
    for y in (-.095,.095):
        s.box((0,y,.028), (.426,.012,.042), WOOD, bevel=.003)
        for x in (-.189,.189):
            s.box((x,y*1.065,.029), (.026,.006,.047), IRON)
            s.rod((x,y,.031), (x,y*1.114,.031), .005, RUST, 6)
    s.make('Flood salvage tray',parent)
    for i, angle in enumerate([-.105,.071,-.065,.138,-.16,.221,-.28]):
        obj = group('Recording %02d'%(i+1),parent,((i%3)*.13-.13,.012*sin(i),.06+.02*(i//3)),(0,0,angle))
        cassette(obj,i)


def wax(parent):
    s, fire = Surface(), Surface()
    for x,y,h,r in [(0,0,.09,.022),(-.039,.017,.048,.016),(.038,.021,.031,.015)]:
        center = V((x,y,0))
        s.rod(center,center+Z*h,r,WAX,10,r*.82)
        s.rod(center+Z*(h-.005),center+Z*(h+.002),r*.85,PAPER,9)
        s.rod(center+Z*(h+.002),center+Z*(h+.003),r*.49,GOLD,8)
        s.rod(center+Z*h,center+Z*(h+.012),.0018,BLACK,5)
        for j in range(4):
            a = pi+j*.86
            d = V((cos(a),sin(a),0))
            s.rod(center+d*r*.8+Z*h,center+d*r*.96+Z*h*(.45+.24*sin(j*4)),.004,WAX,5,.002)
        s.rod(center,center+Z*.005,r*1.45,PAPER,9,r*1.36)
    fire.rod((0,0,.097),(.002,0,.106),.003,GOLD,6,.007)
    fire.rod((.002,0,.106),(-.005,0,.127),.007,GOLD,6,.0004)
    s.make('Spent votives and drips',parent)
    fire.make('Flame',parent,mat='Wick ember')


MODULES = {'service_room':room,'timber_shelves':shelves,'bound_bundle':bundle,'tape_crate':crate,
           'wax_cluster':wax,'riser':riser,'main_valve_visual':wheel,'seep':seep}


def assemble():
    root = group('ServiceChamber')
    room(group('service_room',root),cut=True)
    shelves(group('timber_shelves',root,(0,2.15,0)))
    seep(group('seep',root,(0,0,.02)))
    crate(group('tape_crate',root,(-1.27,1.7,0)))
    riser(group('riser',root,(3.15,-.8,1.5)))
    wheel(group('main_valve_visual',root,(3.15,-.8,1.15),(pi/2,0,0)))
    for i, pos in enumerate(CANDLES):
        wax(group(f'Wax {i+1}',root,pos))
    rng = Random(406)
    for i in range(26):
        x = -2.7+(i//3)*.62+rng.uniform(-.08,.08)
        if i == 15:
            x = .18  # leave the shelf candle its own pool of wax
        parent = group('Bound %02d'%(i+1),root,(x,2.15+rng.uniform(-.06,.06),.78+.62*(i%3)),
                       (0,0,rng.uniform(-.35,.35)))
        parent.scale = (rng.uniform(.74,1.18),rng.uniform(.78,1.15),rng.uniform(.72,1.13))
        bundle(parent,i)
    for name,pos in MARKS.items():
        group(name,root,pos)


def bounds(objects):
    points = [o.matrix_world@v.co for o in objects if o.type=='MESH' for v in o.data.vertices]
    return tuple(V(map(fn,zip(*points))) for fn in [min,max])


def near(actual, expected):
    assert (V(actual)-V(expected)).length < .0001, (actual[:],expected)


def verify(scene, name):
    objects = scene.objects
    def extent(prefix):
        lo, hi = bounds([o for o in objects if o.name.startswith(prefix)])
        return hi-lo
    meshes = [o for o in objects if o.type=='MESH']
    for o in meshes:
        assert o.data.uv_layers.active and all(f.area>0 for f in o.data.polygons), o.name
    if name == 'service_room':
        near(extent('Sump floor'),(7,5,.3))
        near(extent('Roof slab'),(7,5,.3))
        for wall in ('North','South','East','West'):
            assert abs(extent(wall).z-3.2)<.0001
    if name == 'timber_shelves':
        assert abs(extent('Split planks').x-6)<.0001
    if name == 'seep':
        near(extent('Seep')[:2],(6.4,4.4))
    if name == 'riser':
        assert abs(extent('Corroded').z-3)<.0001
    if name == 'main_valve_visual':
        near(extent('Six spoke')[:2],(.44,.44))
    if name == 'chamber':
        for key, pos in MARKS.items():
            assert objects[key].parent.name == 'ServiceChamber'
            near(objects[key].matrix_world.translation,pos)
        for key, pos in {'seep':(0,0,.02),'riser':(3.15,-.8,1.5),'main_valve_visual':(3.15,-.8,1.15),
                         'timber_shelves':(0,2.15,0),'tape_crate':(-1.27,1.7,0)}.items():
            near(objects[key].matrix_world.translation,pos)
        near(objects['main_valve_visual'].matrix_world.to_3x3()@Z,SOUTH)
        for i,pos in enumerate(CANDLES):
            near(objects[f'Wax {i+1}'].matrix_world.translation,pos)
        assert sum(o.name.startswith('Bound ') for o in objects)==26
        assert sum(o.name.startswith('Recording ') for o in objects)==7
    lo,hi = bounds(meshes)
    print('CHECK',name,tuple(round(v,4) for v in hi-lo),
          sum(len(o.data.loop_triangles) for o in meshes),'triangles',flush=True)


def light(pos, color, energy, size, target=None):
    bpy.ops.object.light_add(type='AREA' if target else 'POINT',location=pos)
    lamp = bpy.context.object
    lamp.data.energy = energy
    lamp.data.color = color
    if target:
        lamp.rotation_euler = (V(target)-V(pos)).to_track_quat('-Z','Y').to_euler()
        lamp.data.size = size
    else:
        lamp.data.shadow_soft_size = size


def render(scene, name, output):
    hero = name=='chamber'
    if name=='service_room':
        for obj in scene.objects:
            if obj.name in ('West pour','South pour','Roof slab') or obj.name.startswith('Removable corner'):
                obj.hide_render=True
    bpy.ops.object.camera_add()
    cam = scene.camera = bpy.context.object
    cam.data.clip_start=.001
    scene.world=bpy.data.worlds.new('Neutral')
    scene.world.use_nodes=True
    bg = scene.world.node_tree.nodes['Background']
    if hero:
        cam.location=(-2.26,-4.48,1.68)
        target=V((.39,1.15,1.09))
        cam.data.lens=26
        bg.inputs[0].default_value=(.012,.023,.024,1)
        for p in CANDLES:
            light(V(p)+Z*.16,(1,.39,.081),24,.055)
        light((-.93,-.44,3.3),(.45,.74,.78),67,2.3,(0,1.81,1.12))
        light((1.76,-2.42,2.46),(1,.61,.33),89,1.16,(3.15,-.8,1.15))
        light((-3.28,.79,2.36),(.41,.75,.8),32,1.05,(-1.7,2.15,1.45))
        light((2.24,1.5,2.6),(.54,.87,1),60,.75,(1.9,.4,.31))
    else:
        bg.inputs[0].default_value=(.26,.28,.269,1)
        lo,hi=bounds(o for o in scene.objects if not o.hide_render)
        target=(lo+hi)*.5
        length=(hi-lo).length
        view={'main_valve_visual':(.16,-.43,1),'tape_crate':(.41,-.84,.88),
              'timber_shelves':(.73,-1,.24),'service_room':(-.74,-1,.81),
              'seep':(.34,-1,.69)}.get(name,(.6,-1,.45))
        cam.location=target+V(view)*length*1.7
        cam.data.type='ORTHO'
        inv=(target-cam.location).to_track_quat('-Z','Y').inverted()
        cam.data.ortho_scale=2.33*max(abs((inv@(o.matrix_world@v.co-target))[k])
                                     for o in scene.objects if o.type=='MESH' and not o.hide_render
                                     for v in o.data.vertices for k in (0,1))
        light(target+V((-.48,-.61,.87))*length,(1,.85,.67),54*length**2,length,target)
        light(target+V((.54,.5,.55))*length,(.67,.88,1),32*length**2,length*.55,target)
    cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler()
    scene.render.engine='CYCLES'
    scene.cycles.device='CPU'
    scene.cycles.samples=8 if hero else 3
    scene.cycles.max_bounces=4
    scene.cycles.use_denoising=True
    scene.render.resolution_x,scene.render.resolution_y=(1800,812) if hero else (450,440)
    scene.render.resolution_percentage=100
    scene.render.filepath=str(output)
    bpy.ops.render.render(write_still=True)


def build():
    for d in ('masters','exports'):
        (HERE/d).mkdir(exist_ok=True)
    with TemporaryDirectory(dir=HERE) as tmp:
        folder=Path(tmp)
        atlas=folder/'pump.png'
        subprocess.run(['python',__file__,'--paint',str(atlas)],check=True)
        for i,name in enumerate([*MODULES,'chamber']):
            setup(atlas)
            if name=='chamber':
                assemble()
            else:
                MODULES[name](group(name))
            bpy.context.view_layer.update()
            bpy.ops.wm.save_as_mainfile(filepath=str(HERE/'masters'/f'{name}.blend'),compress=True)
            dest=HERE/'exports'/f'{name}.glb'
            bpy.ops.export_scene.gltf(filepath=str(dest),export_format='GLB',export_yup=True,
                                      export_normals=True,export_texcoords=True,export_animations=False)
            scene=reset()
            bpy.ops.import_scene.gltf(filepath=str(dest))
            bpy.context.view_layer.update()
            verify(scene,name)
            render(scene,name,folder/('interior.png' if name=='chamber' else f'{i}.png'))
        subprocess.run(['python',__file__,'--sheet',tmp],check=True)


if __name__=="__main__":
    build()
