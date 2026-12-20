"""Stage one measured market prop per invocation. Existing masters are protected."""
import importlib
import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(HERE))
sys.path.insert(0, str(HERE.parent))
from check_models import glb, issues, stats
from compare import OUT, SHOTS, capture

GROUPS = {
    "woven": ("basket", "goods_bag"),
    "lob": ("trap",),
    "ritual": ("incense", "flowers", "kite"),
    "fruit": ("bananas",),
    "produce": ("chilis", "driedfish", "herbs"),
    "freight": ("cc0_crate", "cc0_barrel", "cc0_cart"),
    "flora": ("cc0_bamboo", "cc0_bambooleaf", "palm_v0", "palm_v1",
              "palm_v2"),
    "canopy": ("tree_v0", "tree_v1", "tree_v2"),
}


def checkpoint(stem, message):
    with (HERE / "TTD.md").open("a", encoding="utf8") as log:
        log.write(f"\n- {stem} | {message}\n")


def checked_cotton():
    # Woven oxide and indigo checks with a restrained rice-coloured selvedge.
    image = bpy.data.images.new("Work cotton", 128, 256, alpha=False)
    pixels = []
    for y in range(256):
        for x in range(128):
            stripes = (x % 32 < 14) + (y % 32 < 14)
            color = [(0.12, .23, .23), (.52, .22, .16), (.78, .38, .19)][stripes]
            if x % 32 in (16, 18) or y % 32 in (16, 18):
                color = (.74, .59, .39)
            if min(x, 127-x) < 4 or min(y, 255-y) < 5:
                color = (.13, .24, .24)
            shade = (.85 + .15 * ((x+y) % 2)) * min(1, .63 + y/110)
            pixels.extend([c * shade for c in color] + [1])
    image.pixels[:] = pixels
    image.pack()
    mat = bpy.data.materials.new("Faded checks")
    mat.use_nodes = True
    tree = mat.node_tree
    shader = tree.nodes.get("Principled BSDF")
    shader.inputs["Roughness"].default_value = .93
    tex = tree.nodes.new("ShaderNodeTexImage")
    tex.image = image
    tree.links.new(tex.outputs["Color"], shader.inputs["Base Color"])
    mat.use_backface_culling = False
    return mat


def boat_hull():
    hull = bpy.data.objects["boat_hull"]
    # Blender world metres, following the measured bench edges at Y .425 and .675.
    profile = [(.393,.474), (.403,.56), (.413,.657), (.418,.677),
               (.428,.684), (.48,.684), (.61,.684), (.673,.684),
               (.683,.678), (.689,.65), (.697,.537)]
    verts, faces, uv = [], [], []
    distance = [0]
    for a, b in zip(profile, profile[1:]):
        distance.append(distance[-1] + math.dist(a, b))
    cols = 13
    for row, (y, z) in enumerate(profile):
        hang = max(0, .675-z)
        for col in range(cols):
            u = col / (cols-1)
            fold = math.sin(14*u + row*.16) + .5*math.sin(25*u)
            x = .016 + u*.34 + hang*.12 + (y-.55)*.05
            dy = hang*.075*fold - .005*x
            dz = hang*(.2*u + .03*fold) + .002*(fold+1.5)
            verts.append((x, y+dy, z+dz))
            uv.append((u, distance[row]/distance[-1]))
            if row and col:
                i = len(verts)-1
                faces.append((i-cols-1, i-cols, i, i-1))
    mesh = bpy.data.meshes.new("Bench drape")
    mesh.from_pydata(verts, [], faces)
    layer = mesh.uv_layers.new()
    for loop in mesh.loops:
        layer.data[loop.index].uv = uv[loop.vertex_index]
    mesh.materials.append(checked_cotton())
    cloth = bpy.data.objects.new("Work_cloth", mesh)
    bpy.context.collection.objects.link(cloth)
    cloth.parent = hull
    cloth.matrix_parent_inverse = hull.matrix_world.inverted()


def candle():
    def profile(name, sides, rings):
        obj = bpy.data.objects[name]
        inverse = obj.matrix_world.inverted()
        vertices, faces = [], []
        for row, ring in enumerate(rings):
            for i in range(sides):
                a = math.tau*i/sides
                x, y, z, radius = ring(a)
                vertices.append(inverse @ Vector((x+radius*math.cos(a), y+radius*math.sin(a), z)))
                if row:
                    j = row*sides+i
                    k = row*sides+(i+1)%sides
                    faces.append((j-sides, k-sides, k, j))
        faces.extend([tuple(reversed(range(sides))), tuple(range(len(vertices)-sides, len(vertices)))])
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(vertices, [], faces)
        mesh.materials.append(obj.active_material)
        obj.data = mesh

    def lip(a):
        return .102 + .002*math.sin(3*a) + .0015*math.cos(5*a)

    profile("wax", 16, [
        lambda a: (0, 0, .008, .016),
        lambda a: (0, 0, lip(a)-.002, .015),
        lambda a: (0, 0, lip(a), .0135),
        lambda a: (0, 0, .098, .0105),
        lambda a: (0, 0, .096, .009),
    ])
    # Original pool top is at 101 mm. Sink it below the lip, retaining wick contact.
    for v in bpy.data.objects["pool"].data.vertices:
        v.co.z -= .0035
    for v in bpy.data.objects["wick"].data.vertices:
        v.co.z -= .0035
        if v.co.z > 0:
            v.co.x -= .003
    for name, bottom in zip(("drip", "drip.001", "drip.002"), (.066, .055, .043)):
        centre = bpy.data.objects[name].matrix_world.translation
        angle = math.atan2(centre.y, centre.x)

        def bead(z, radius, offset):
            return lambda a: (offset*math.cos(angle), offset*math.sin(angle), z, radius)

        profile(name, 7, [bead(bottom, .0009, .0156), bead(bottom+.003, .0031, .0156),
                          bead(bottom+.008, .0018, .0155), bead(lip(angle)-.005, .0024, .0148),
                          bead(lip(angle)-.001, .0028, .0128)])
    for name, color in [("wax", (.86,.58,.19)), ("waxdark", (.49,.24,.042)), ("wick", (.05,.022,.009))]:
        shader = bpy.data.materials[name].node_tree.nodes.get("Principled BSDF")
        shader.inputs["Base Color"].default_value = (*color, 1)



def bounds():
    points = [o.matrix_world @ Vector(v) for o in bpy.context.scene.objects
              if o.type == "MESH" for v in o.bound_box]
    return [list(map(f, zip(*points))) for f in (min, max)]


def build(stem):
    group = next((name for name, models in GROUPS.items() if stem in models), None)
    module = importlib.import_module(group) if group else None
    author = getattr(module, stem) if module else {"boat_hull": boat_hull, "candle": candle}[stem]
    source, = (HERE.parents[1] / "assets").rglob(stem+".glb")
    master = HERE / "masters" / (stem+".blend")
    target = HERE / "exports" / source.name
    for path in (master, target):
        if path.exists():
            raise FileExistsError(f"Archive the previous revision first: {path}")
        path.parent.mkdir(exist_ok=True)
    *xyz, scale = map(float, (OUT / (stem+".txt")).read_text().split())
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(source))
    before = bounds()
    original = {o.name: (o.parent and o.parent.name, o.matrix_world.copy())
                for o in bpy.context.scene.objects}
    checkpoint(stem, f"Imported {source.name}, {len(original)} original nodes. Starting fitted edit.")
    author()
    bpy.context.view_layer.update()
    bpy.ops.wm.save_as_mainfile(filepath=str(master))
    bpy.ops.export_scene.gltf(filepath=str(target), export_format="GLB")
    checkpoint(stem, "Master saved and GLB exported. Pending fresh import checks.")
    src, dst = glb(source), glb(target)
    errors = list(issues(src, dst))
    if errors:
        raise ValueError(errors)
    direction = SHOTS.get(stem, ("market", (.65, -1, .55)))[1]
    if stem == "trap":
        # The story-correct lob is much taller. Retain the initial source capture
        # and add a matched pair framed to the larger candidate.
        frame = capture(target, direction, OUT / "trap-after.png")
        capture(source, direction, OUT / "trap-matched.png", frame)
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=str(target))
    else:
        capture(target, direction, OUT / (stem+"-after.png"), (Vector(xyz), scale))
    for name, (parent, matrix) in original.items():
        o = bpy.data.objects[name]
        if (o.parent and o.parent.name) != parent or any(
                abs(v) > 1e-5 for row in o.matrix_world - matrix for v in row):
            raise ValueError(f"Transform or parent mismatch: {name}")
    if stem == "boat_hull":
        cloth = bpy.data.objects["Work_cloth"]
        points = [cloth.matrix_world @ v.co for v in cloth.data.vertices]
        top = [v.z for v in points if .45 < v.y < .65]
        if not top or min(top) < .681 or max(top) > .691 or min(v.z for v in points) < .43:
            raise ValueError("Check drape clearance against bench and floorboards")
    report = dict(source=stats(src), candidate=stats(dst), before=before, after=bounds())
    if module:
        module.verify(stem)
        side = (-.55, .85, 1.6 if stem in ("basket", "trap") else .32)
        capture(target, side, OUT / (stem+"-detail.png"))
    (HERE / (stem+".json")).write_text(json.dumps(report, indent=2)+"\n")
    checkpoint(stem, f"Reimport passed. Triangles/primitives {stats(src)} to {stats(dst)}. Visual review pending.")


if __name__ == "__main__":
    stem, = sys.argv[sys.argv.index("--")+1:]
    build(stem)


