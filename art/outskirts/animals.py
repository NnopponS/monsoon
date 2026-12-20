"""Local animal candidates with Godot-compatible motion nodes."""
import sys
from pathlib import Path
from math import cos, sin, tau
import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0,str(HERE.parent/"hardware"))
from shutter import xyz, node, attach, surface, capture, glb, stats
from pier import beam


def section(parent, name, rows, mat, sides=10):
    # Each cross section specifies forward distance, shoulder height and half widths.
    verts,faces = [],[]
    for row,(z,h,w,r) in enumerate(rows):
        for i in range(sides):
            a = tau*i/sides
            verts.append(xyz((w*cos(a),h+r*sin(a),z)))
            if row:
                j = row*sides+i
                k = row*sides+(i+1)%sides
                faces.append((j-sides,k-sides,k,j))
    faces.extend([tuple(reversed(range(sides))),tuple(range(len(verts)-sides,len(verts)))])
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    mesh.materials.append(mat)
    return node(name,parent,data=mesh)


def oval(parent,name,centre,radii,mat,tilt=0,level=1):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=level,radius=1)
    obj = attach(bpy.context.object,name,parent,centre)
    obj.scale = tuple(map(abs,xyz(radii)))
    obj.rotation_euler.x = tilt
    obj.data.materials.append(mat)
    return obj


def chicken(root):
    section(root,"body",[(-.109,.177,.021,.026),(-.064,.147,.066,.057),
                         (0,.134,.079,.068),(.064,.143,.063,.06),(.095,.164,.036,.043)],rust)
    head = node("head",root,(0,.24,.09))
    oval(head,"Skull",(0,0,0),(.039,.04,.045),ochre,level=2)
    oval(root,"Hackle",(0,.164,.084),(.042,.051,.048),ochre,.50,2)
    beam(head,"Beak",(0,-.007,.034),(0,-.013,.068),.013,.001,gold)
    for i in range(3):
        oval(head,"Comb",(0,.036,.017-i*.016),(.008,.014+i*.002,.014),red)
    oval(head,"Wattle",(0,-.028,.031),(.009,.018,.009),red)
    for s in (-1,1):
        oval(head,"Eye",(s*.031,.007,.020),(.006,.006,.006),black)
        wing = oval(root,"Wing",(s*.060,.146,-.014),(.023,.041,.077),dark,.24,2)
        wing.rotation_euler.z = -.12*s
        for i in range(3):
            beam(root,"Primary",(s*.078,.144-.009*i,.007),(s*.055,.192-.011*i,-.102),
                 .009,.004,ochre if i==0 else rust)
        beam(root,"Shank",(s*.03,.097,.008),(s*.03,.012,0),.009,.005,gold)
        for i in (-1,0,1):
            beam(root,"Toe",(s*.03,.011,0),(s*.03+i*.018,.004,.035-.009*abs(i)),.005,.002,gold)
        beam(root,"Spur",(s*.03,.012,0),(s*.03,.004,-.019),.004,.002,gold)
    for i in range(-2,3):
        feather = oval(root,"Sickle",(i*.012,.212,-.106),(.011,.067,.019),black if i%2 else dark,-.62)
        feather.rotation_euler.y = i*.14


def dog(root):
    section(root,"body",[(-.225,.31,.026,.039),(-.18,.294,.075,.088),
                         (-.1,.302,.069,.067),(.005,.283,.078,.084),
                         (.117,.278,.089,.107),(.175,.303,.081,.096),(.214,.33,.044,.060)],ochre,12)
    beam(root,"Neck",(0,.31,.152),(0,.427,.242),.087,.058,ochre)
    oval(root,"Bib",(0,.293,.18),(.060,.082,.039),cream,.38,2)
    head = node("head",root,(0,.42,.26))
    section(head,"Skull",[(-.078,.005,.025,.04),(-.033,.008,.065,.069),
                         (.028,.003,.067,.065),(.069,-.009,.046,.041)],ochre)
    section(head,"Muzzle",[(.036,-.026,.046,.04),(.101,-.029,.035,.03),
                           (.136,-.029,.026,.022)],cream,8)
    oval(head,"Nose",(0,-.018,.133),(.029,.018,.019),black)
    oval(head,"Jaw",(0,-.049,.092),(.037,.012,.043),dark)
    tail = node("tail",root,(0,.36,-.191))
    arc = [(0,-.018,.019),(0,.023,-.071),(0,.083,-.127),(0,.146,-.121),(0,.166,-.068)]
    for i,(a,b) in enumerate(zip(arc,arc[1:])):
        radius = .022-.004*i
        beam(tail,"Curl",a,b,radius,radius-.004,cream if i==3 else ochre)
        if i:
            oval(tail,"Joint",a,(radius,)*3,ochre)
    for s in (-1,1):
        ear = oval(head,"Ear",(s*.049,.064,-.018),(.033,.061,.022),dark,-.12)
        ear.rotation_euler.y = .27*s
        oval(head,"Eye",(s*.044,.009,.058),(.012,.011,.012),black)
        oval(head,"Brow",(s*.04,.029,.051),(.015,.007,.011),cream)
        x = s*.057
        for front in (False,True):
            z = .146 if front else -.153
            oval(root,"Shoulder" if front else "Haunch",(x,.242,z),
                 (.037,.083,.052 if front else .062),ochre,.23 if front else -.35,2)
            knee = (x,.139,z-.022 if front else z+.042)
            ankle = (x,.067,z if front else z-.033)
            beam(root,"Upper",(x,.232,z),knee,.032,.021,ochre)
            beam(root,"Lower",knee,ankle,.022,.014,ochre)
            beam(root,"Sock",ankle,(x,.025,z),.015,.018,cream)
            oval(root,"Paw",(x,.019,z+.014),(.025,.02,.042),cream,level=2)


def batch(parent):
    children = [obj for obj in parent.children if obj.type=="MESH"]
    if not children:
        return
    bpy.ops.object.select_all(action="DESELECT")
    for obj in children:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = children[0]
    bpy.ops.object.join()
    children[0].name = parent.name+"_surface"


def check(stem):
    scene = bpy.context.scene.objects
    root = scene["chicken_0" if stem=="chicken" else "soi_dog"]
    head = scene["head"]
    assert head.parent==root
    feet = min((obj.matrix_world@v.co).z for obj in scene if obj.type=="MESH" for v in obj.data.vertices)
    assert abs(feet)<.005,feet
    if stem=="chicken":
        assert (head.location-xyz((0,.24,.09))).length<1e-5
        head.location = xyz((0,.11,.14))
        bpy.context.view_layer.update()
        assert min((head.children[0].matrix_world@v.co).z for v in head.children[0].data.vertices)>.05
    else:
        tail = scene["tail"]
        assert tail.parent==root
        tail.rotation_mode="XYZ"
        tip = tail.children[0]
        rest = max((tip.matrix_world@v.co).z for v in tip.data.vertices)
        for angle in (-.35,.35):
            tail.rotation_euler.y = angle
            bpy.context.view_layer.update()
            assert max(abs((tip.matrix_world@v.co).x) for v in tip.data.vertices)>.05
            assert abs(max((tip.matrix_world@v.co).z for v in tip.data.vertices)-rest)<.025


if __name__=="__main__":
    for stem in sys.argv[sys.argv.index("--")+1:]:
        author = {"chicken":chicken,"dog":dog}[stem]
        master = HERE/"masters"/(stem+".blend")
        target = HERE/"exports"/(stem+".glb")
        for path in (master,target):
            path.parent.mkdir(exist_ok=True)
            if path.exists():
                raise FileExistsError(path)
        bpy.ops.wm.read_factory_settings(use_empty=True)
        rust = surface("Chestnut",(.29,.073,.018),0,.86)
        ochre = surface("Buff",(.53,.256,.074),0,.87)
        cream = surface("Cream",(.77,.585,.33),0,.83)
        dark = surface("Sable",(.096,.039,.021),0,.85)
        black = surface("Ink",(.018,.024,.022),0,.5)
        gold = surface("Spur",(.62,.311,.052),0,.64)
        red = surface("Comb",(.52,.027,.01),0,.66)
        root = node("chicken_0" if stem=="chicken" else "soi_dog")
        author(root)
        bpy.context.view_layer.update()
        bpy.ops.wm.save_as_mainfile(filepath=str(master))
        for obj in [o for o in bpy.context.scene.objects if o.type=="EMPTY"]:
            batch(obj)
        bpy.ops.export_scene.gltf(filepath=str(target),export_format="GLB")
        capture(target,(1,-.64,.27),HERE/(stem+".png"))
        check(stem)
        bpy.context.scene.render.filepath = str(HERE/(stem+"-pose.png"))
        bpy.ops.render.render(write_still=True)
        with (HERE/"TTD.md").open("a",encoding="utf8") as log:
            log.write(f"\n- {stem} reimport and pose checks passed, triangles/primitives {stats(glb(target))}. Review both frames.\n")

