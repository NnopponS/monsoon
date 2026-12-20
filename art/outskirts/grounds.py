"""Separate local props for the existing school, temple and paddy instances."""
from math import pi, tau, sin, cos
from pathlib import Path
import sys
import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0,str(HERE))
from animals import batch, oval, node, beam, capture, glb, stats, surface
from shutter import pin, block, xyz
from pickups import lathe


def bench(root):
    for side in (-1,1):
        block(root,"Seat",(0,.32,side*.102), (1.4,.102,.195),oak,.009)
        block(root,"Trestle",(side*.5,.135,0),(.12,.27,.34),dark,.009)
        block(root,"Shoe",(side*.5,.035,0),(.126,.07,.346),green)
        for end in (-1,1):
            pin(root,"Peg",(side*.5,.37,end*.11),.014,.005,dark,"y")
    block(root,"Brace",(0,.145,0),(.94,.067,.067),oak)


def blades(root, height, spread, count):
    verts, faces = [],[]
    for i in range(count):
        angle = 2.4*i
        dx,dz = cos(angle),sin(angle)
        reach = spread*(.62+.38*cos(3.1*i))
        h = height*(1-.34*(i%3)/2)
        k = len(verts)
        for lean,y,width in ((.17,0,.013),(.42,.69,.01),(.84,.94,.004)):
            for s in (-1,1):
                verts.append(xyz((reach*lean*dx-s*width*dz,y*h,reach*lean*dz+s*width*dx)))
        verts.append(xyz((reach*dx,h,reach*dz)))
        faces.extend([(k,k+1,k+3,k+2),(k+2,k+3,k+5,k+4),(k+4,k+5,k+6)])
    mesh = bpy.data.meshes.new("Blades")
    mesh.from_pydata(verts,[],faces)
    mesh.materials.append(olive)
    return node("Tuft",root,data=mesh)


def planter(root):
    pin(root,"Tin",(0,.16,0),.117,.32,green,"y")
    for y in (.02,.233,.309):
        pin(root,"Bead",(0,y,0),.12,.012,dark,"y")
    pin(root,"Soil",(0,.32,0),.11,.012,earth,"y")
    blades(root,.30,.175,17).location.z=.30


def grass(root):
    blades(root,.46,.132,5)


def paddy(root):
    blades(root,.58,.19,12)
    for i in range(3):
        a=tau*i/3
        end=(.044*cos(a),.61-.042*i,.044*sin(a))
        beam(root,"Stem",(0,0,0),end,.004,.002,olive)
        last = end
        for j in range(4):
            r=.044+.017*j
            point = (r*cos(a),end[1]-.006*j*j,r*sin(a))
            if j:
                beam(root,"Panicle",last,point,.002,.0015,straw)
            oval(root,"Grain",point,(.008,.017,.008),straw)
            last = point


def scrub(root):
    for i in range(6):
        a=i*tau/6
        oval(root,"Crown",(.48*cos(a),.04,.42*sin(a)),(.49,.33+.075*(i%2),.51),olive)
    oval(root,"Centre",(0,.14,0),(.74,.47,.68),olive)


def altar(root):
    block(root,"Slab",(0,.361,0),(.90,.078,.5),oak,.008)
    for s in (-1,1):
        for t in (-1,1):
            block(root,"Leg",(.35*s,.164,.16*t),(.084,.328,.084),dark)
        block(root,"Apron",(0,.29,.16*s),(.77,.081,.037),red)
    pot = lathe("Incense pot",16,[(.116,0,0),(.17,.131,0),(.163,.185,1),
                                  (.155,.19,1),(.145,.18,0),(.11,.018,0)],[earth,bronze])
    pot.parent=root
    pot.location.z=.40
    pin(root,"Ash",(0,.565,0),.151,.012,straw,"y")
    for i in range(4):
        x=-.06+i*.045
        beam(root,"SpentStick",(x,.566,-.04+i%2*.06),(x+.01*(i-2),.68+.012*i,-.04+i%2*.06),.005,.004,dark)


def stone_lamp(root):
    pin(root,"Stone",(0,.25,0),.116,.5,moss,"y")
    block(root,"Shoulder",(0,.54,0),(.34,.085,.34),moss,.016)
    block(root,"Window",(0,.69,0),(.158,.218,.158),straw)
    for s in (-1,1):
        for t in (-1,1):
            block(root,"Pillar",(.088*s,.69,.088*t),(.028,.222,.028),dark)
    pin(root,"Cap",(0,.813,0),.168,.049,moss,"y")
    pin(root,"Finial",(0,.852,0),.051,.036,dark,"y")


def flag(root):
    pin(root,"Mast",(0,1.8,0),.035,3.6,iron,"y")
    vertices,faces=[],[]
    # The source specifies plain red cloth. Leave school text to the live board.
    for i in range(10):
        t=i/9
        for y in (0,.4):
            vertices.append(xyz((.035+.62*t,3.1+y-.11*t*t,.042*t*sin(10*t+y))))
        if i:
            j=i*2
            faces.append((j-2,j,j+1,j-1))
    mesh=bpy.data.meshes.new("Rain-heavy cloth")
    mesh.from_pydata(vertices,[],faces)
    mesh.materials.append(red)
    node("Cloth",root,data=mesh)


def sandals(root):
    for s in (-1,1):
        shoe=node("Sandal",root,(.081*s,.012,.038*s))
        shoe.rotation_euler.z=.17*s
        pin(shoe,"Sole",(0,0,0),.053,.024,dark,"y").scale.y=2.55
        for side in (-1,1):
            beam(shoe,"Strap",(side*.047,.007,-.012),(0,.043,.077),.007,.009,green)
        pin(shoe,"ToePeg",(0,.026,.076),.007,.043,green,"y")


def broom(root):
    beam(root,"Handle",(0,.2,0),(-.27,1.1,0),.016,.014,oak)
    for i in range(9):
        beam(root,"Reeds",(.018*(i-4),0,.008*(i%3)),(-.016,.27,0),.012,.006,straw)
    pin(root,"Binding",(0,.221,0),.033,.038,red,"y")


SPECS = {bench:.371,planter:.60,grass:.46,paddy:.627,scrub:1.0,altar:.72,
         stone_lamp:.87,flag:3.6,sandals:.061,broom:1.10}
if __name__=="__main__":
    for make,expected in SPECS.items():
        stem=make.__name__
        if stem not in sys.argv[sys.argv.index("--")+1:]:
            continue
        master=HERE/"masters"/(stem+".blend")
        target=HERE/"exports"/(stem+".glb")
        if master.exists() or target.exists():
            raise FileExistsError(stem)
        with (HERE/"TTD.md").open("a",encoding="utf8") as log:
            log.write(f"\n- {stem} authoring, target height {expected} m.\n")
        bpy.ops.wm.read_factory_settings(use_empty=True)
        oak=surface("Sun-worn timber",(.24,.135,.061),0,.85)
        dark=surface("Wet fibre",(.065,.041,.026),0,.9)
        green=surface("Paint",(.054,.107,.091),.18)
        olive=surface("Olive",(.12,.19,.062),0,.88)
        straw=surface("Straw",(.61,.408,.136),0,.92)
        red=surface("Weathered red",(.32,.032,.018),0,.82)
        moss=surface("Moss",(.099,.117,.072),0,.9)
        earth=surface("Earthenware",(.29,.091,.038),0,.79)
        bronze=surface("Bronze",(.32,.182,.076),.46)
        iron=surface("Tin",(.205,.2,.168),.41)
        root=node(stem)
        make(root)
        bpy.context.view_layer.update()
        bpy.ops.wm.save_as_mainfile(filepath=str(master))
        if stem!="sandals":
            batch(root)
        bpy.ops.export_scene.gltf(filepath=str(target),export_format="GLB")
        capture(target,(.64,-1,.36),HERE/(stem+".png"))
        points=[(o.matrix_world@v.co).z for o in bpy.context.scene.objects if o.type=="MESH" for v in o.data.vertices]
        height=max(points)-min(points)
        assert abs(height-expected)<max(.008,.12*expected),(stem,height)
        if stem!="scrub":
            assert abs(min(points))<.012
        with (HERE/"TTD.md").open("a",encoding="utf8") as log:
            log.write(f"\n- {stem} reimport height {height:.3f} m, triangles/primitives {stats(glb(target))}. Visual review pending.\n")
