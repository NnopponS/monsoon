"""One editable windlass gear and one shared flare cartridge."""
from pathlib import Path
from math import atan2, cos, sin, tau, hypot
import sys
import bpy

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(HERE))
from shutter import surface, capture, glb, stats


def lathe(name, sides, profile, materials, teeth=False):
    verts, faces, slots = [], [], []
    for row, (radius, height, material) in enumerate(profile):
        for j in range(sides):
            a = tau*(j-.5)/sides
            r = radius
            if teeth:
                # Two shoulders and a flat crown per tooth.
                a = tau*((j//6)*6+(-.82,-.40,.40,.82,2.25,3.75)[j%6])/sides
                r += (.029 if radius >= .098 and j%6 in (1,2) else 0)
            x, y = r*cos(a), r*sin(a)
            verts.append((x,-height,y) if teeth else (x,y,height))
            i = row*sides+j
            k = row*sides+(j+1)%sides
            n = len(profile)*sides
            faces.append((i,k,(k+sides)%n,(i+sides)%n))
            slots.append(material)
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    for mat in materials:
        mesh.materials.append(mat)
    for poly, slot in zip(mesh.polygons, slots):
        poly.material_index = slot
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def gear():
    iron = surface("Oiled steel",(.093,.076,.058),.55,.43)
    wear = surface("Bare teeth",(.36,.29,.19),.68,.34)
    rust = surface("Oxide recess",(.165,.055,.026),.26,.79)
    return lathe("WindlassGear",48,[
        (.102,-.019,0),(.102,.016,1),(.099,.021,0),(.083,.021,2),
        (.078,.014,0),(.060,.025,1),(.045,.025,0),
        (.045,-.019,0)], [iron,wear,rust], True)


def flare():
    paper = surface("Pressed red card",(.42,.031,.014),0,.82)
    brass = surface("Tarnished base",(.55,.325,.084),.76,.38)
    fold = surface("Crimp shadow",(.112,.018,.008),0,.9)
    obj = lathe("FlareCartridge",16,[
        (.019,0,1),(.019,.003,1),(.0186,.004,1),(.0186,.019,1),
        (.018,.020,0),(.018,.095,2),(.018,.097,0),(.018,.111,2),
        (.0178,.112,0),(.018,.118,0),(.016,.120,2),(.014,.118,0),
        (.003,.116,2),(.003,0,1)], [paper,brass,fold])
    # Close both ends with recessed plugs.
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    inner = [f for f in bm.faces if all(hypot(v.co.x,v.co.y)<.004 for v in f.verts)]
    bmesh.ops.delete(bm, geom=inner, context="FACES_ONLY")
    for face in bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary])["faces"]:
        face.material_index = 2 if face.calc_center_median().z>.1 else 1
    bm.to_mesh(obj.data)
    bm.free()
    return obj


def stage(stem, make):
    master = HERE/"masters"/(stem+".blend")
    target = HERE/"exports"/(stem+".glb")
    if master.exists() or target.exists():
        raise FileExistsError(stem)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    obj = make()
    bpy.context.view_layer.update()
    bpy.ops.wm.save_as_mainfile(filepath=str(master))
    bpy.ops.export_scene.gltf(filepath=str(target), export_format="GLB")
    capture(target, (.48,-1,.44), HERE/(stem+".png"))
    obj, = [o for o in bpy.context.scene.objects if o.type=="MESH"]
    points = [obj.matrix_world @ v.co for v in obj.data.vertices]
    if stem == "gear":
        assert abs(min(hypot(v.x,v.z) for v in points)-.045)<1e-5
        assert len({round(atan2(v.z,v.x),4) for v in points
                    if hypot(v.x,v.z)>.13})==16
    else:
        assert abs(min(v.z for v in points))<1e-5 and abs(max(v.z for v in points)-.12)<1e-5
        assert abs(max(hypot(v.x,v.y) for v in points)-.019)<1e-5
    print(stem,stats(glb(target)))


if __name__ == "__main__":
    stem, = sys.argv[sys.argv.index("--")+1:]
    stage(stem, {"gear": gear, "flare": flare}[stem])

