"""Opening desk, in millimetres. Check the two visible states separately."""
import sys
from itertools import combinations
from math import ceil, floor
from pathlib import Path

import bmesh
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
from mathutils.geometry import convex_hull_2d

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from room_audit import HERE, bpy, load


def mesh(folder, name, xyz=(0, 0, 0), yaw=0, placement=None):
    load(folder / (name + ".glb"))
    transform = Matrix.Translation(xyz) @ Matrix.Rotation(yaw, 4, "Z")
    if placement is not None:
        transform = placement @ transform
    points, faces = [], []
    for obj in bpy.context.scene.objects:
        if obj.type == "MESH":
            base = len(points)
            world = transform @ obj.matrix_world
            points.extend((world @ v.co) * 1000 for v in obj.data.vertices)
            faces.extend(tuple(base + i for i in p.vertices) for p in obj.data.polygons)
    assert faces, name
    return BVHTree.FromPolygons(points, faces), points


def fit(points, pivot):
    # A lower hull face beneath the pivot defines a three-point resting plane.
    hull = bmesh.new()
    centre = Vector(pivot) * 1000
    for p in points:
        hull.verts.new(p - centre)
    bmesh.ops.convex_hull(hull, input=list(hull.verts))
    hull.normal_update()
    def height(face):
        return face.normal.dot(face.verts[0].co) / face.normal.z
    face = max((f for f in hull.faces if f.normal.z < -.01), key=height)
    rotation = face.normal.rotation_difference(Vector((0, 0, -1))).to_matrix().to_4x4()
    hull.free()
    bottom = min((rotation @ (v - centre)).z for v in points)
    target = Vector(pivot)
    # The packet's third tip otherwise sits on the bevel at y = -127.39 mm.
    if pivot[0] == -.34:
        target.y -= .004
    target.z = (780.005 - bottom) / 1000
    print("FIT", tuple(round(v, 8) for v in rotation.to_quaternion()), round(target.z*1000, 5))
    return Matrix.Translation(target) @ rotation @ Matrix.Translation(-Vector(pivot))


def support(room, prop, vertices, pivot):
    xs, ys, _ = zip(*vertices)
    probes = {(x, y) for x in range(ceil(min(xs)), floor(max(xs)) + 1)
              for y in range(ceil(min(ys)), floor(max(ys)) + 1)}
    # Rays on a triangle boundary can miss the very tip supporting the packet.
    tips = {}
    for v in vertices:
        tips[v.x, v.y] = min(v.z, tips.get((v.x, v.y), v.z))
    probes.update(tips)
    gaps, contacts = [], []
    for x, y in probes:
        base = prop.ray_cast((x, y, 700), (0, 0, 1))[0]
        if base is None and (x, y) not in tips:
            continue
        # Cast below the ceiling. A board seam can expose a lower shelf.
        desk = room.ray_cast((x, y, 810), (0, 0, -1))[0]
        if desk is None or desk.z < 770:
            continue
        gap = min(base.z if base else float("inf"), tips.get((x, y), float("inf"))) - desk.z
        gaps.append(gap)
        if abs(gap) <= .01:
            contacts.append(Vector((x, y)))
    assert gaps
    hull = [contacts[i] for i in convex_hull_2d(contacts)] if contacts else []
    centre = Vector(pivot[:2]) * 1000
    sides = [(b-a).cross(centre-a) for a, b in zip(hull, hull[1:] + hull[:1])]
    inside = len(hull) >= 3 and (min(sides) > 0 or max(sides) < 0)
    print("SUPPORT", len(contacts), "/", len(gaps), "gap mm", round(min(gaps), 4),
          round(max(gaps), 4), "pivot inside", inside, "room pairs", len(room.overlap(prop)))
    return inside and min(gaps) >= 0 and not room.overlap(prop)


for folder, trial in ((HERE.parents[1] / "assets/ch1_p00", False), (HERE / "exports", False),
                      (HERE / "exports", True)):
    room, _ = mesh(folder, "room_set")
    visible = {}
    passed = []
    for name, xyz, yaw in (
        ("wet_packet_closed", (-.34, -.07, .78), .1396263),
        ("wet_packet_open", (-.34, -.07, .78), .1396263),
        ("fon_cassette", (-.14, -.14, .781), -.1919862),
        ("unlabelled_cassette", (.035, -.15, .781), .1570796),
    ):
        prop, vertices = mesh(folder, name, xyz, yaw)
        if trial:
            if name != "wet_packet_open":
                placement = fit(vertices, xyz)
            prop, vertices = mesh(folder, name, xyz, yaw, placement)
        print("ITEM", folder.name, name, "lowest", round(min(v.z for v in vertices), 4))
        origin = placement @ Vector(xyz) if trial else xyz
        passed.append(support(room, prop, vertices, origin))
        if name != "wet_packet_closed":
            visible[name] = prop
    for a, b in combinations(visible, 2):
        print("PAIRS", a, b, len(visible[a].overlap(visible[b])))
        if trial:
            assert not visible[a].overlap(visible[b])
    if trial:
        assert all(passed), passed
