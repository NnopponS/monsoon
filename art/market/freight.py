"""Fitted wear passes for the three CC0 cargo props.

The functions edit the already-imported source scene in place.  They rely on the
single-surface vertex-colour pipeline documented by tools/blender/convert_prop.py.
"""

import math

import bpy
from mathutils import Vector


def _mesh_object(name):
    obj = bpy.data.objects.get(name)
    if obj is None or obj.type != "MESH":
        raise LookupError(f"Expected imported mesh object {name!r}")
    return obj


def _bounds(obj):
    points = [obj.matrix_world @ v.co for v in obj.data.vertices]
    if not points:
        raise ValueError(f"{obj.name}: mesh has no vertices")
    low = Vector((min(p.x for p in points), min(p.y for p in points), min(p.z for p in points)))
    high = Vector((max(p.x for p in points), max(p.y for p in points), max(p.z for p in points)))
    return low, high


def _color_layer(mesh):
    layer = mesh.color_attributes.get("Color")
    if layer is None and mesh.color_attributes:
        layer = mesh.color_attributes[0]
    if layer is None:
        raise ValueError(f"{mesh.name}: expected the source vertex colour attribute")
    if layer.domain not in {"CORNER", "POINT"}:
        raise ValueError(f"{mesh.name}: unsupported colour attribute domain {layer.domain}")
    return layer


def _color_index(layer, loop_index, vertex_index):
    return vertex_index if layer.domain == "POINT" else loop_index


def _loop_records(obj):
    mesh = obj.data
    layer = _color_layer(mesh)
    world = obj.matrix_world
    for poly in mesh.polygons:
        for loop_index in poly.loop_indices:
            vertex_index = mesh.loops[loop_index].vertex_index
            color_index = _color_index(layer, loop_index, vertex_index)
            yield (loop_index, vertex_index, color_index,
                   world @ mesh.vertices[vertex_index].co, layer.data[color_index].color)


def _clamp(value, low=0.0, high=1.0):
    return max(low, min(high, value))


def _smoothstep(edge0, edge1, value):
    if edge0 == edge1:
        return 0.0
    t = _clamp((value - edge0) / (edge1 - edge0))
    return t * t * (3.0 - 2.0 * t)


def _mix_color(a, b, amount):
    amount = _clamp(amount)
    return tuple(a[i] * (1.0 - amount) + b[i] * amount for i in range(3)) + (a[3],)


def _patch01(point, center, radii):
    distance = sum(((point[i] - center[i]) / radii[i]) ** 2 for i in range(3))
    return 1.0 - _smoothstep(0.18, 1.0, distance)


def _hash01(value):
    hashed = math.sin(value * 127.1 + 31.7) * 43758.5453
    return hashed - math.floor(hashed)


def _warm_wood(color):
    r, g, b = color[:3]
    return r > g * 1.04 and g >= b * 1.02 and r - b > 0.055 and r > 0.14


def _tint(obj, choose, wood_only=True):
    mesh = obj.data
    layer = _color_layer(mesh)
    changed = 0
    for _loop, vertex_index, color_index, point, old in _loop_records(obj):
        if wood_only and not _warm_wood(old):
            continue
        picked = choose(point, old)
        if picked is None:
            continue
        target, strength = picked
        strength = _clamp(strength)
        if strength <= 0.0:
            continue
        layer.data[color_index].color = _mix_color(old, target, strength)
        changed += 1
    mesh.update()
    return changed


def _check_contract(obj, stem, dimensions, triangles, tolerance=0.012):
    low, high = _bounds(obj)
    actual = high - low
    if len(obj.data.loop_triangles) != triangles:
        raise ValueError(f"{stem}: triangle count changed {triangles} -> {len(obj.data.loop_triangles)}")
    for axis, expected in enumerate(dimensions):
        if abs(actual[axis] - expected) > tolerance:
            raise ValueError(
                f"{stem}: bounds axis {axis} changed {expected:.3f} -> {actual[axis]:.3f}")
    if abs(low.z) > 0.0005:
        raise ValueError(f"{stem}: base moved from ground plane by {low.z:.5f} m")
    if obj.parent is not None or "RootNode" not in bpy.context.scene.objects:
        raise ValueError(f"{stem}: RootNode and mesh must remain sibling roots")
    if len(obj.data.materials) != 1:
        raise ValueError(f"{stem}: expected the original single material slot")
    _color_layer(obj.data)
    return low, high


# M13 ---------------------------------------------------------------------


def _crate_frame(point, low, high):
    cx = (low.x + high.x) * 0.5
    cy = (low.y + high.y) * 0.5
    hx = max((high.x - low.x) * 0.5, 1e-6)
    hy = max((high.y - low.y) * 0.5, 1e-6)
    height = max(high.z - low.z, 1e-6)
    ex = abs(point.x - cx) / hx
    ey = abs(point.y - cy) / hy
    outer = max(ex, ey)
    vertical_rail = ex > 0.74 and ey > 0.74
    top_rail = point.z > high.z - height * 0.17 and outer > 0.74
    return ex, ey, vertical_rail, top_rail, vertical_rail or top_rail


def _crate_patch_weights(point, low, high):
    cx = (low.x + high.x) * 0.5
    cy = (low.y + high.y) * 0.5
    hx = (high.x - low.x) * 0.5
    hy = (high.y - low.y) * 0.5
    height = high.z - low.z
    patches = [
        ((cx - hx * 0.32, low.y, high.z - height * 0.055),
         (hx * 0.24, hy * 0.19, height * 0.078)),
        ((high.x, cy - hy * 0.18, high.z - height * 0.060),
         (hx * 0.19, hy * 0.29, height * 0.078)),
        ((high.x - hx * 0.02, low.y + hy * 0.02, low.z + height * 0.52),
         (hx * 0.20, hy * 0.20, height * 0.27)),
        ((low.x, high.y - hy * 0.20, low.z + height * 0.43),
         (hx * 0.19, hy * 0.26, height * 0.24)),
        ((cx + hx * 0.28, high.y, high.z - height * 0.070),
         (hx * 0.24, hy * 0.19, height * 0.078)),
    ]
    return [_patch01(point, center, radii) for center, radii in patches]


def _crate_wear_weight(point, low, high):
    _ex, _ey, _vertical, _top, rail = _crate_frame(point, low, high)
    height = high.z - low.z
    if not rail or point.z < low.z + height * 0.11:
        return 0.0
    return max(_crate_patch_weights(point, low, high))


def cc0_crate():
    """Wear handling scars into exposed rails without altering the base footprint."""
    obj = _mesh_object("Crate")
    mesh = obj.data
    low, high = _bounds(obj)
    cx = (low.x + high.x) * 0.5
    cy = (low.y + high.y) * 0.5
    height = high.z - low.z
    world_inverse = obj.matrix_world.to_3x3().inverted()
    moved = 0

    for vertex in mesh.vertices:
        point = obj.matrix_world @ vertex.co
        weight = _crate_wear_weight(point, low, high)
        if weight <= 0.0:
            continue
        ex, ey, _vertical, _top, _rail = _crate_frame(point, low, high)
        delta = Vector((0.0, 0.0, 0.0))
        inset = (0.0012 + 0.0031 * weight) * weight
        if ex > 0.72:
            delta.x -= inset if point.x >= cx else -inset
        if ey > 0.72:
            delta.y -= inset if point.y >= cy else -inset
        if point.z > high.z - height * 0.13:
            delta.z -= 0.0016 * weight
        if delta.length > 0.0:
            vertex.co += world_inverse @ delta
            moved += 1
    if moved < 12:
        raise ValueError(f"cc0_crate: rail wear matched only {moved} vertices")
    mesh.update()

    def wear_color(point, _old):
        weight = _crate_wear_weight(point, low, high)
        if weight <= 0.0:
            return None
        if weight > 0.52:
            return (0.22, 0.085, 0.028), min(0.70, 0.30 + 0.46 * weight)
        return (0.73, 0.47, 0.23), min(0.62, 0.23 + 0.37 * weight)

    tinted = _tint(obj, wear_color)
    if tinted < 20:
        raise ValueError(f"cc0_crate: rail colour wear matched only {tinted} corners")


# M14 ---------------------------------------------------------------------


def _barrel_band(point, low, high):
    cx = (low.x + high.x) * 0.5
    cy = (low.y + high.y) * 0.5
    rx = (high.x - low.x) * 0.5
    ry = (high.y - low.y) * 0.5
    radius_max = max(rx, ry, 1e-6)
    height = high.z - low.z
    radial = math.hypot(point.x - cx, point.y - cy)
    if radial < radius_max * 0.52:
        return 0.0, 0.0, 0, 0.0
    if point.z < low.z + height * 0.075 or point.z > low.z + height * 0.48:
        return 0.0, 0.0, 0, 0.0

    angle = (math.atan2(point.y - cy, point.x - cx) + math.tau) % math.tau
    sector = int(angle / math.tau * 12.0) % 12
    jitter = ((sector % 4) - 1.5) * 0.004 + (_hash01(sector + 3.0) - 0.5) * 0.004
    line = low.z + height * 0.265 + jitter
    relative = point.z - line
    crisp = 1.0 - _smoothstep(0.006, 0.021, abs(relative))
    below = line - point.z
    fade = 1.0 - _smoothstep(0.0, 0.065, below) if below > 0.0 else 0.0
    stave_position = (angle / (math.tau / 12.0)) % 1.0
    seam_distance = min(stave_position, 1.0 - stave_position)
    seam_collect = 1.0 - _smoothstep(0.03, 0.16, seam_distance)
    weight = max(crisp, fade * (0.55 + 0.25 * seam_collect))
    return _clamp(weight), crisp, sector, line


def cc0_barrel():
    """Paint a broken algae tide line only onto warm wooden stave corners."""
    obj = _mesh_object("Barrel")
    low, high = _bounds(obj)

    def waterline(point, _old):
        weight, crisp, _sector, _line = _barrel_band(point, low, high)
        if weight <= 0.0:
            return None
        broad = (0.10, 0.23, 0.17)
        dense = (0.045, 0.145, 0.125)
        target = tuple(broad[i] * (1.0 - crisp) + dense[i] * crisp for i in range(3))
        return target, min(0.86, 0.55 + 0.25 * weight + 0.20 * crisp)

    tinted = _tint(obj, waterline)
    if tinted < 24:
        raise ValueError(f"cc0_barrel: stave waterline matched only {tinted} corners")


# M15 ---------------------------------------------------------------------


def _cart_bed_bounds(low, high):
    cx = (low.x + high.x) * 0.5
    hx = (high.x - low.x) * 0.5
    length = high.y - low.y
    height = high.z - low.z
    bed_y0 = low.y + length * 0.38
    bed_y1 = high.y - length * 0.015
    bed_z0 = low.z + height * 0.34
    bed_z1 = low.z + height * 0.64
    return cx, hx, bed_y0, bed_y1, bed_z0, bed_z1


def _cart_sag_weight(point, low, high):
    cx, hx, bed_y0, bed_y1, bed_z0, bed_z1 = _cart_bed_bounds(low, high)
    if not (bed_y0 < point.y < bed_y1 and bed_z0 < point.z < bed_z1):
        return 0.0
    across = abs(point.x - cx) / max(hx * 0.64, 1e-6)
    if across >= 1.0:
        return 0.0
    along = (point.y - bed_y0) / max(bed_y1 - bed_y0, 1e-6)
    along = math.sin(math.pi * _clamp(along)) ** 0.65
    zrel = (point.z - bed_z0) / max(bed_z1 - bed_z0, 1e-6)
    lower_boards = 1.0 - _smoothstep(0.45, 1.0, zrel)
    return (math.cos(across * math.pi * 0.5) ** 2) * along * lower_boards


def _cart_load_weight(point, low, high):
    cx, hx, bed_y0, bed_y1, bed_z0, bed_z1 = _cart_bed_bounds(low, high)
    if not (bed_y0 < point.y < bed_y1 and bed_z0 < point.z < bed_z1):
        return 0.0
    bed_length = bed_y1 - bed_y0
    bed_height = bed_z1 - bed_z0
    # Source boards have no middle loops. Wear sits on their exposed ends.
    patches = [
        ((-.09,-.36,.455),(.095,.050,.048)),
        ((.15,.45,.452),(.075,.055,.042)),
    ]
    return max(_patch01(point, center, radii) for center, radii in patches)


def _cart_chip_weight(point, low, high):
    cx, hx, bed_y0, bed_y1, bed_z0, bed_z1 = _cart_bed_bounds(low, high)
    length = bed_y1 - bed_y0
    height = bed_z1 - bed_z0
    if point.z < bed_z0 + height * 0.28 or point.z > bed_z1 + height * 0.12:
        return 0.0
    if not (bed_y0 < point.y < bed_y1):
        return 0.0
    best = 0.0
    for index, fraction in enumerate((0.38, 0.52, 0.71, 0.86)):
        side = -1.0 if index % 2 == 0 else 1.0
        center = (cx + side * hx * 0.76, bed_y0 + length * fraction,
                  bed_z0 + height * (0.35 + 0.03 * (index % 2)))
        radii = (hx * 0.20, length * 0.065, height * 0.18)
        best = max(best, _patch01(point, center, radii))
    return best


def _cart_grip_weight(point, low, high):
    cx = (low.x + high.x) * 0.5
    hx = (high.x - low.x) * 0.5
    length = high.y - low.y
    height = high.z - low.z
    t = (point.y - low.y) / max(length, 1e-6)
    xrel = abs(point.x - cx) / max(hx, 1e-6)
    if t > 0.28 or xrel < 0.12 or xrel > 0.88:
        return 0.0
    if point.z < low.z + height * 0.22 or point.z > low.z + height * 0.54:
        return 0.0
    return 1.0 - _smoothstep(0.16, 0.28, t)


def cc0_cart():
    """Sag the cargo bed slightly and polish/chip the hand and load contact zones."""
    obj = _mesh_object("Cart")
    mesh = obj.data
    low, high = _bounds(obj)
    world_inverse = obj.matrix_world.to_3x3().inverted()
    moved = 0
    global _bed_reference
    _bed_reference = set()
    for vertex in mesh.vertices:
        point = obj.matrix_world @ vertex.co
        weight = _cart_sag_weight(point, low, high)
        if weight <= 0.0:
            continue
        _bed_reference.add(tuple(point))
        vertex.co += world_inverse @ Vector((0.0, 0.0, -0.0068 * weight))
        moved += 1
    if moved < 12:
        raise ValueError(f"cc0_cart: cargo-bed sag matched only {moved} vertices")
    mesh.update()

    def contact_wear(point, _old):
        grip = _cart_grip_weight(point, low, high)
        if grip > 0.0:
            return (0.20, 0.075, 0.025), min(0.78, 0.48 + 0.32 * grip)
        chip = _cart_chip_weight(point, low, high)
        if chip > 0.0:
            return (0.76, 0.50, 0.26), min(0.68, 0.38 + 0.30 * chip)
        load = _cart_load_weight(point, low, high)
        if load > 0.0:
            return (0.23, 0.13, 0.045), min(0.76, 0.42 + 0.35 * load)
        return None

    tinted = _tint(obj, contact_wear)
    if tinted < 30:
        raise ValueError(f"cc0_cart: load-point wear matched only {tinted} corners")


# Verification ------------------------------------------------------------


def _verify_crate():
    obj = _mesh_object("Crate")
    low, high = _check_contract(obj, "cc0_crate", (0.550, 0.550, 0.550), 784)

    base = [obj.matrix_world @ v.co for v in obj.data.vertices if (obj.matrix_world @ v.co).z < low.z + 0.018]
    if len(base) < 4:
        raise ValueError("cc0_crate: not enough base vertices survived reimport")
    if max(p.x for p in base) - min(p.x for p in base) < 0.548:
        raise ValueError("cc0_crate: stacking footprint narrowed in X")
    if max(p.y for p in base) - min(p.y for p in base) < 0.548:
        raise ValueError("cc0_crate: stacking footprint narrowed in Y")

    dark = 0
    patches = set()
    for _loop, _vertex, _color_index, point, color in _loop_records(obj):
        weights = _crate_patch_weights(point, low, high)
        weight = max(weights)
        if weight <= 0.0:
            continue
        r, g, b = color[:3]
        if weight > 0.25 and r < 0.54 and g < 0.34 and b < 0.20 and r > g * 1.15:
            dark += 1
            patches.add(weights.index(weight))
    if dark < 8 or len(patches) < 2:
        raise ValueError("cc0_crate: worn rail colour did not survive GLB reimport")


def _verify_barrel():
    obj = _mesh_object("Barrel")
    low, high = _check_contract(obj, "cc0_barrel", (0.619, 0.614, 0.800), 1312, tolerance=0.008)

    sector_hits = {}
    stained = 0
    neutral_hoops = 0
    for _loop, _vertex, _color_index, point, color in _loop_records(obj):
        weight, _crisp, sector, _line = _barrel_band(point, low, high)
        if weight <= 0.0:
            continue
        r, g, b = color[:3]
        if g > r * 1.04 and b > r * 0.72 and g > 0.14:
            stained += 1
            sector_hits.setdefault(sector, []).append(point.z)
        spread = max(color[:3]) - min(color[:3])
        if spread < 0.065 and .14 < r < .20 and b > g > r:
            neutral_hoops += 1
    if stained < 24:
        raise ValueError("cc0_barrel: waterline colour did not survive GLB reimport")
    if len(sector_hits) < 8:
        raise ValueError("cc0_barrel: waterline does not continue around the staves")
    tops = [max(zs) for zs in sector_hits.values() if len(zs) >= 2]
    if len(tops) >= 5 and max(tops) - min(tops) < 0.004:
        raise ValueError("cc0_barrel: waterline is suspiciously uniform across stave seams")
    if neutral_hoops < 12:
        raise ValueError("cc0_barrel: pale hoop colour was swallowed by the waterline")


def _verify_cart():
    obj = _mesh_object("Cart")
    low, high = _check_contract(obj, "cc0_cart", (0.696, 1.398, 1.200), 2659)
    cx = (low.x + high.x) * 0.5
    hx = (high.x - low.x) * 0.5

    left_contact = right_contact = False
    for vertex in obj.data.vertices:
        point = obj.matrix_world @ vertex.co
        if point.z < low.z + 0.004:
            if point.x < cx - hx * 0.68:
                left_contact = True
            if point.x > cx + hx * 0.68:
                right_contact = True
    if not (left_contact and right_contact):
        raise ValueError("cc0_cart: one or both wheels lost ground contact")

    # The bed is triangulated at board ends. Compare each moved point
    # with its measured source, avoiding an assumed centre cross-section.
    from mathutils.kdtree import KDTree
    tree = KDTree(len(obj.data.vertices))
    for v in obj.data.vertices:
        tree.insert(obj.matrix_world@v.co,v.index)
    tree.balance()
    shifts = []
    for raw in _bed_reference:
        p = Vector(raw)
        drop = .0068*_cart_sag_weight(p,low,high)
        _,_,error = tree.find(p-Vector((0,0,drop)))
        assert error<.00001, error
        shifts.append(drop)
    assert len(shifts)>=6 and max(shifts)>.001, (len(shifts),max(shifts))

    grip_dark = load_dark = pale_chips = 0
    canopy_red = canopy_cream = 0
    for _loop, _vertex, _color_index, point, color in _loop_records(obj):
        r, g, b = color[:3]
        if _cart_grip_weight(point, low, high) > 0.0 and r < 0.56 and g < 0.33 and b < 0.18:
            grip_dark += 1
        if _cart_load_weight(point, low, high) > 0.0 and r < 0.26 and g < 0.16 and b < 0.08:
            load_dark += 1
        if _cart_chip_weight(point, low, high) > 0.0 and r > 0.4 and g > 0.23 and b > 0.09:
            pale_chips += 1
        zrel = (point.z - low.z) / max(high.z - low.z, 1e-6)
        if zrel > 0.76:
            if .23<r<.30 and g<.075 and b<.05:
                canopy_red += 1
            if r > 0.55 and g > 0.42 and b > 0.28 and abs(r - g) < 0.28:
                canopy_cream += 1
    if grip_dark < 4:
        raise ValueError("cc0_cart: darkened hand-contact wear did not survive GLB reimport")
    if load_dark < 8:
        raise ValueError("cc0_cart: cargo-bed scuffing did not survive GLB reimport")
    if pale_chips < 4:
        raise ValueError("cc0_cart: pale side-rail chips did not survive GLB reimport")
    if canopy_red < 8 or canopy_cream < 8:
        raise ValueError("cc0_cart: striped canopy colours were not preserved")


def verify(stem):
    if stem == "cc0_crate":
        _verify_crate()
    elif stem == "cc0_barrel":
        _verify_barrel()
    elif stem == "cc0_cart":
        _verify_cart()
    else:
        raise ValueError(f"cargo verifier does not know stem {stem!r}")
