"""Art-directed fitted edits for market flora.

The stem functions mutate an already imported Blender scene in place.  They do
not import, export, render, save, or read files.  ``verify(stem)`` is intended
for the reimported candidate GLB and raises a specific exception when the
source contract or the requested edit is missing.
"""

import math

import bpy
from mathutils import Vector


_PROBE = {
    "cc0_bamboo": {
        "objects": 2, "meshes": 1, "verts": 1344, "tris": 644,
        "dims": (0.875, 0.921, 4.500), "zmin": 0.0, "zmax": 4.5,
        "xy_tol": 0.006, "zmax_tol": 0.003,
    },
    "cc0_bambooleaf": {
        "objects": 2, "meshes": 1, "verts": 180, "tris": 82,
        "dims": (1.643, 0.310, 2.200), "zmin": 0.0, "zmax": 2.2,
        "xy_tol": 0.006, "zmax_tol": 0.003,
    },
    "palm_v0": {
        "objects": 1, "meshes": 1, "verts": 8745, "tris": 6996,
        "dims": (6.118, 5.609, 7.269), "zmin": -0.026, "zmax": 7.243,
        "xy_tol": 0.24, "zmax_tol": 0.035,
    },
    "palm_v1": {
        "objects": 1, "meshes": 1, "verts": 7515, "tris": 6068,
        "dims": (5.741, 6.128, 8.197), "zmin": -0.028, "zmax": 8.169,
        "xy_tol": 0.012, "zmax_tol": 0.36,
    },
    "palm_v2": {
        "objects": 1, "meshes": 1, "verts": 7815, "tris": 6208,
        "dims": (6.076, 5.800, 7.881), "zmin": -0.016, "zmax": 7.864,
        "xy_tol": 0.006, "zmax_tol": 0.003,
    },
}


def _clamp(value, low=0.0, high=1.0):
    return max(low, min(high, value))


def _smoothstep(edge0, edge1, value):
    if edge0 == edge1:
        return 0.0
    t = _clamp((value - edge0) / (edge1 - edge0))
    return t * t * (3.0 - 2.0 * t)


def _angle_distance(a, b):
    return abs((a - b + math.pi) % math.tau - math.pi)


def _sector_weight(theta, center, width):
    distance = _angle_distance(theta, center)
    if distance >= width:
        return 0.0
    return 0.5 + 0.5 * math.cos(math.pi * distance / width)


def _mesh_objects():
    return [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]


def _model_objects():
    return [obj for obj in bpy.context.scene.objects if obj.type not in {"CAMERA", "LIGHT"}]


def _require_object(name):
    obj = bpy.data.objects.get(name)
    if obj is None or obj.type != "MESH":
        raise KeyError("missing mesh object %r" % name)
    return obj


def _points(obj):
    return [obj.matrix_world @ vertex.co for vertex in obj.data.vertices]


def _world_bounds(objects):
    points = [point for obj in objects for point in _points(obj)]
    if not points:
        raise ValueError("scene has no mesh vertices")
    low = Vector((min(p.x for p in points), min(p.y for p in points), min(p.z for p in points)))
    high = Vector((max(p.x for p in points), max(p.y for p in points), max(p.z for p in points)))
    return low, high


def _triangles(mesh):
    mesh.calc_loop_triangles()
    return len(mesh.loop_triangles)


def _check_contract(stem):
    spec = _PROBE[stem]
    model_objects = _model_objects()
    mesh_objects = _mesh_objects()
    if len(model_objects) != spec["objects"]:
        raise ValueError("%s object count %d, expected %d" % (stem, len(model_objects), spec["objects"]))
    if len(mesh_objects) != spec["meshes"]:
        raise ValueError("%s mesh object count %d, expected %d" % (stem, len(mesh_objects), spec["meshes"]))
    if len({obj.data.as_pointer() for obj in mesh_objects}) != len(mesh_objects):
        raise ValueError("%s mesh datablock sharing or loss detected" % stem)
    vertices = sum(len(obj.data.vertices) for obj in mesh_objects)
    triangles = sum(_triangles(obj.data) for obj in mesh_objects)
    # glTF splits shared corners at colour and normal discontinuities.
    if not spec["verts"] <= vertices <= triangles * 3:
        raise ValueError("%s vertex count %d, expected %d" % (stem, vertices, spec["verts"]))
    if triangles != spec["tris"]:
        raise ValueError("%s triangle count %d, expected %d" % (stem, triangles, spec["tris"]))
    low, high = _world_bounds(mesh_objects)
    dims = high - low
    for axis in (0, 1):
        if abs(dims[axis] - spec["dims"][axis]) > spec["xy_tol"]:
            raise ValueError("%s footprint axis %d %.5f m, expected %.5f m" % (
                stem, axis, dims[axis], spec["dims"][axis]))
    if abs(low.z - spec["zmin"]) > 0.003:
        raise ValueError("%s base moved to %.5f m, expected %.5f m" % (stem, low.z, spec["zmin"]))
    if abs(high.z - spec["zmax"]) > spec["zmax_tol"]:
        raise ValueError("%s height top %.5f m, expected %.5f m" % (stem, high.z, spec["zmax"]))
    return mesh_objects, low, high


def _check_uvs_and_images(stem):
    for obj in _mesh_objects():
        for layer in obj.data.uv_layers:
            for uv in layer.data:
                if not (math.isfinite(uv.uv.x) and math.isfinite(uv.uv.y)):
                    raise ValueError("%s corrupt UV on %s" % (stem, obj.name))
    for image in bpy.data.images:
        if image.source == "FILE" and not image.packed_file:
            raise ValueError("%s unpacked or external image after reimport: %s" % (stem, image.name))


def _move_vertex_world(obj, index, delta):
    if delta.length == 0.0:
        return
    local_delta = obj.matrix_world.to_3x3().inverted() @ delta
    obj.data.vertices[index].co += local_delta


# Existing CC0 corner-colour surface ---------------------------------------


def _color_layer(mesh):
    layer = mesh.color_attributes.get("Color")
    if layer is None and len(mesh.color_attributes):
        layer = mesh.color_attributes[0]
    if layer is None:
        raise ValueError("%s: expected the source vertex colour attribute" % mesh.name)
    if layer.domain not in {"CORNER", "POINT"}:
        raise ValueError("%s: unsupported colour attribute domain %s" % (mesh.name, layer.domain))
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


def _mix_color(a, b, amount):
    amount = _clamp(amount)
    return tuple(a[i] * (1.0 - amount) + b[i] * amount for i in range(3)) + (a[3],)


def _cc0_frame(obj):
    low, high = _world_bounds([obj])
    height = max(high.z - low.z, 1e-6)
    base_cut = low.z + min(0.34, height * 0.14)
    base = [p for p in _points(obj) if p.z <= base_cut]
    if len(base) < 4:
        base = _points(obj)
    axis = Vector((sum(p.x for p in base) / len(base), sum(p.y for p in base) / len(base), 0.0))
    return low, high, axis


def _horizontal_distance(point, axis):
    return math.hypot(point.x - axis.x, point.y - axis.y)


def _bamboo_node_centers(obj, low, high, axis):
    thin = [p.z for p in _points(obj) if _horizontal_distance(p, axis) < 0.145]
    if len(thin) < 16:
        raise ValueError("cc0_bamboo: too few culm vertices to measure node loops")
    width = 0.025
    bins = {}
    for z in thin:
        bins.setdefault(int(round(z / width)), []).append(z)
    groups = []
    for key in sorted(bins):
        if groups and key - groups[-1][-1] <= 2:
            groups[-1].append(key)
        else:
            groups.append([key])
    centers = []
    for group in groups:
        zs = [z for key in group for z in bins[key]]
        z = sum(zs) / len(zs)
        if low.z + 0.10 < z < high.z - 0.08 and len(zs) >= 3:
            centers.append((z, len(zs)))
    centers.sort()
    spaced = []
    for z, weight in centers:
        if not spaced or z - spaced[-1][0] > 0.18:
            spaced.append((z, weight))
        elif weight > spaced[-1][1]:
            spaced[-1] = (z, weight)
    centers = [z for z, _weight in spaced]
    if len(centers) < 4:
        height = high.z - low.z
        centers = [low.z + height * (index + 1) / 9.0 for index in range(8)]
    return centers


def _node_weight(point, centers):
    nearest = min(range(len(centers)), key=lambda i: abs(point.z - centers[i]))
    distance = abs(point.z - centers[nearest])
    return nearest, 1.0 - _smoothstep(0.012, 0.046, distance)


def cc0_bamboo():
    """Fade existing culm node bands without moving the base or adding surfaces."""
    obj = _require_object("Bamboo_4")
    mesh = obj.data
    layer = _color_layer(mesh)
    low, high, axis = _cc0_frame(obj)
    centers = _bamboo_node_centers(obj, low, high, axis)
    changed = 0
    bands = set()
    culm_seen = 0
    for _loop, _vertex, color_index, point, old in _loop_records(obj):
        if _horizontal_distance(point, axis) > 0.145:
            continue
        culm_seen += 1
        band, weight = _node_weight(point, centers)
        if weight <= 0.0:
            continue
        znorm = (point.z - low.z) / max(high.z - low.z, 1e-6)
        if znorm < 0.38:
            target = (0.075, 0.155, 0.125)
            strength = 0.66 * weight
        else:
            target = (0.54, 0.52, 0.255)
            strength = 0.72 * weight
        layer.data[color_index].color = _mix_color(old, target, strength)
        changed += 1
        if weight > 0.25:
            bands.add(band)
    mesh.update()
    if culm_seen < 40:
        raise ValueError("cc0_bamboo: culm mask matched only %d corners" % culm_seen)
    if changed < 16 or len(bands) < 4:
        raise ValueError("cc0_bamboo: node fade matched %d corners across %d bands" % (changed, len(bands)))


def _bambooleaf_terms(point, low, high, axis, max_radius):
    radial = _horizontal_distance(point, axis) / max(max_radius, 1e-6)
    znorm = (point.z - low.z) / max(high.z - low.z, 1e-6)
    score = 0.62 * radial + 0.38 * znorm
    tip = _smoothstep(0.48, 0.65, score)
    theta = math.atan2(point.y - axis.y, point.x - axis.x)
    exposure = 0.40 * znorm + 0.60 * math.cos(theta - 0.55)
    sun = tip * _smoothstep(0.08, 0.48, exposure)
    shade = tip * _smoothstep(-0.02, 0.36, -exposure)
    return tip, sun, shade, radial, znorm


def cc0_bambooleaf():
    """Break repeated leaf-tip values inside the existing corner-colour surface."""
    obj = _require_object("Bamboo_1")
    mesh = obj.data
    layer = _color_layer(mesh)
    low, high, axis = _cc0_frame(obj)
    max_radius = max(_horizontal_distance(p, axis) for p in _points(obj))
    sun_changed = shade_changed = 0
    for _loop, _vertex, color_index, point, old in _loop_records(obj):
        tip, sun, shade, _radial, znorm = _bambooleaf_terms(point, low, high, axis, max_radius)
        if tip <= 0.0 or (_horizontal_distance(point, axis) < 0.075 and znorm < 0.66):
            continue
        if sun >= shade and sun > 0.0:
            target = (0.49, 0.48, 0.215)
            amount = min(0.74, 0.38 + 0.40 * sun)
            layer.data[color_index].color = _mix_color(old, target, amount)
            sun_changed += 1
        elif shade > 0.0:
            target = (0.060, 0.155, 0.125)
            amount = min(0.70, 0.34 + 0.40 * shade)
            layer.data[color_index].color = _mix_color(old, target, amount)
            shade_changed += 1
    mesh.update()
    if sun_changed < 5 or shade_changed < 5:
        raise ValueError("cc0_bambooleaf: tip split matched sun %d, shade %d corners" % (sun_changed, shade_changed))


# Palm connected-piece fitting ---------------------------------------------


def _mesh_components(mesh):
    neighbours = [set() for _ in range(len(mesh.vertices))]
    for poly in mesh.polygons:
        ids = list(poly.vertices)
        for a, b in zip(ids, ids[1:] + ids[:1]):
            neighbours[a].add(b)
            neighbours[b].add(a)
    component_of = [-1] * len(mesh.vertices)
    components = []
    for seed in range(len(mesh.vertices)):
        if component_of[seed] != -1:
            continue
        index = len(components)
        stack = [seed]
        component_of[seed] = index
        verts = set()
        while stack:
            current = stack.pop()
            verts.add(current)
            for other in neighbours[current]:
                if component_of[other] == -1:
                    component_of[other] = index
                    stack.append(other)
        components.append({"verts": verts, "mat_counts": {}, "faces": 0, "polys": []})
    for poly in mesh.polygons:
        if not poly.vertices:
            continue
        component = components[component_of[poly.vertices[0]]]
        component["faces"] += 1
        component["polys"].append(poly.index)
        component["mat_counts"][poly.material_index] = component["mat_counts"].get(poly.material_index, 0) + 1
    return [component for component in components if component["faces"]]


def _component_metrics(obj, component):
    mesh = obj.data
    coords = [obj.matrix_world @ mesh.vertices[index].co for index in component["verts"]]
    low = Vector((min(p.x for p in coords), min(p.y for p in coords), min(p.z for p in coords)))
    high = Vector((max(p.x for p in coords), max(p.y for p in coords), max(p.z for p in coords)))
    center = sum(coords, Vector((0.0, 0.0, 0.0))) / len(coords)
    dominant = max(component["mat_counts"], key=component["mat_counts"].get)
    return {"low": low, "high": high, "center": center, "dominant": dominant,
            "span": high.z - low.z, "width": high.x - low.x, "depth": high.y - low.y}


def _mat_key(material):
    name = material.name.lower() if material else ""
    if "." in name and name.rsplit(".", 1)[1].isdigit():
        name = name.rsplit(".", 1)[0]
    if "leaf_dark" in name or "dark_sun_tip" in name:
        return "leaf_dark"
    if "sun_tip" in name or name == "leaf" or name.startswith("leaf."):
        return "leaf"
    if "bark_ring" in name:
        return "bark_ring"
    if "bark" in name:
        return "bark"
    if "rib" in name:
        return "rib"
    if "coconut" in name or "coco" in name:
        return "coconut"
    return name


def _palm_parts(obj):
    mesh = obj.data
    rows = []
    for component in _mesh_components(mesh):
        metrics = _component_metrics(obj, component)
        material = mesh.materials[metrics["dominant"]] if metrics["dominant"] < len(mesh.materials) else None
        rows.append((component, metrics, _mat_key(material)))
    bark_points = []
    for component, _metrics, key in rows:
        if key != "bark":
            continue
        bark_points.extend(obj.matrix_world @ mesh.vertices[index].co for index in component["verts"])
    if len(bark_points) < 12:
        raise ValueError("%s: bark trunk component missing or too small" % obj.name)
    top_z = max(p.z for p in bark_points)
    top = [p for p in bark_points if p.z >= top_z - 0.22]
    crown = sum(top, Vector((0.0, 0.0, 0.0))) / len(top)
    return rows, crown


def _horizontal_crown_distance(point, crown):
    return math.hypot(point.x - crown.x, point.y - crown.y)


def _rib_metrics(obj, rows, crown):
    ribs = []
    for component, _metrics, key in rows:
        if key != "rib":
            continue
        points = {index: obj.matrix_world @ obj.data.vertices[index].co for index in component["verts"]}
        by_radius = sorted(points.items(), key=lambda pair: _horizontal_crown_distance(pair[1], crown))
        sample = max(4, int(len(by_radius) * 0.12))
        base = sum((p for _i, p in by_radius[:sample]), Vector((0.0, 0.0, 0.0))) / sample
        tip = sum((p for _i, p in by_radius[-sample:]), Vector((0.0, 0.0, 0.0))) / sample
        max_radius = max(_horizontal_crown_distance(p, crown) for p in points.values())
        if max_radius < 1.2:
            continue
        ribs.append({"component": component, "points": points, "base": base, "tip": tip,
                     "maxr": max_radius, "droop": tip.z - base.z})
    if len(ribs) < 8:
        raise ValueError("palm: expected at least eight frond rib components, found %d" % len(ribs))
    return ribs


def _rib_direction(rib):
    direction = Vector((rib["tip"].x - rib["base"].x, rib["tip"].y - rib["base"].y, 0.0))
    if direction.length < 1e-6:
        return Vector((1.0, 0.0, 0.0))
    return direction.normalized()


def _leaflets_for_rib(obj, rows, rib):
    direction = _rib_direction(rib)
    rib_points = list(rib["points"].values())
    found = []
    for component, metrics, key in rows:
        if key not in {"leaf", "leaf_dark"}:
            continue
        center = metrics["center"]
        rel = Vector((center.x - rib["base"].x, center.y - rib["base"].y, 0.0))
        projection = rel.dot(direction)
        frac = projection / max(rib["maxr"], 1e-6)
        nearest = min((center - p).length for p in rib_points)
        if projection > 0.0 and 0.40 < frac < 1.14 and nearest < 0.76:
            found.append({"component": component, "metrics": metrics, "frac": frac})
    found.sort(key=lambda item: item["frac"])
    return found


def _leaf_base_tip_ids(obj, component, rib_points):
    measured = []
    for index in component["verts"]:
        point = obj.matrix_world @ obj.data.vertices[index].co
        distance = min((point - rib_point).length for rib_point in rib_points)
        measured.append((distance, index))
    measured.sort()
    if len(measured) < 3:
        raise ValueError("palm leaflet component has fewer than three vertices")
    half = max(1, len(measured) // 2)
    return [index for _d, index in measured[:half]], [index for _d, index in measured[half:]]


def palm_v0():
    """Split the tip of the lowest existing frond without touching its socket."""
    obj = _require_object("PalmTree")
    rows, crown = _palm_parts(obj)
    ribs = _rib_metrics(obj, rows, crown)
    rib = min(ribs, key=lambda item: item["droop"])
    leaflets = [item for item in _leaflets_for_rib(obj, rows, rib) if item["frac"] > 0.76]
    if len(leaflets) < 4:
        raise ValueError("palm_v0: only %d terminal leaflets found on the low frond" % len(leaflets))
    direction = _rib_direction(rib)
    side = Vector((-direction.y, direction.x, 0.0))
    prepared = []
    rib_points = list(rib["points"].values())
    for item in leaflets:
        base_ids, tip_ids = _leaf_base_tip_ids(obj, item["component"], rib_points)
        prepared.append((item, tip_ids))

    for index, point in rib["points"].items():
        frac = _horizontal_crown_distance(point, crown) / max(rib["maxr"], 1e-6)
        weight = _smoothstep(0.76, 0.97, frac)
        if weight > 0.0:
            _move_vertex_world(obj, index, side * (0.018 * weight) + Vector((0.0, 0.0, -0.075 * weight)))
    for rank, (item, tip_ids) in enumerate(prepared):
        sign = 1.0 if rank % 2 == 0 else -1.0
        downstream = 0.170 if sign > 0.0 else -0.025
        weight = 0.75 + 0.25 * item["frac"]
        delta = direction * (downstream * weight) + side * (sign * 0.115 * weight) + Vector((0.0, 0.0, -0.055 * weight))
        for index in tip_ids:
            _move_vertex_world(obj, index, delta)
    obj.data.update()


def palm_v1():
    """Give the crown a wind-weighted droop sector and a lifted opposite sector."""
    obj = _require_object("PalmTree")
    rows, crown = _palm_parts(obj)
    target_ids = set()
    for component, _metrics, key in rows:
        if key in {"leaf", "leaf_dark", "rib"}:
            target_ids.update(component["verts"])
    radii = []
    for index in target_ids:
        point = obj.matrix_world @ obj.data.vertices[index].co
        radii.append(_horizontal_crown_distance(point, crown))
    max_radius = max(radii)
    moved = 0
    for index in sorted(target_ids):
        point = obj.matrix_world @ obj.data.vertices[index].co
        rel = Vector((point.x - crown.x, point.y - crown.y, 0.0))
        radius = rel.length
        if radius < 0.38:
            continue
        theta = math.atan2(rel.y, rel.x)
        low_sector = _sector_weight(theta, -0.65, 0.95)
        high_sector = _sector_weight(theta, 2.35, 0.85)
        falloff = _smoothstep(0.38, max_radius * 0.88, radius)
        dz = (-0.36 * low_sector + 0.25 * high_sector) * falloff
        if abs(dz) > 1e-5:
            _move_vertex_world(obj, index, Vector((0.0, 0.0, dz)))
            moved += 1
    obj.data.update()
    if moved < 400:
        raise ValueError("palm_v1: asymmetric droop moved only %d canopy vertices" % moved)


def _copy_tinted_material(source, name, rgb):
    material = bpy.data.materials.get(name)
    if material is None:
        material = source.copy() if source is not None else bpy.data.materials.new(name)
        material.name = name
    material.diffuse_color = (*rgb, 1.0)
    if material.use_nodes and material.node_tree:
        shader = material.node_tree.nodes.get("Principled BSDF")
        if shader:
            base = shader.inputs.get("Base Color")
            if base:
                if base.is_linked:
                    # Preserve the original image link and add a glTF-style multiply tint.
                    link = base.links[0]
                    from_socket = link.from_socket
                    try:
                        mix = material.node_tree.nodes.new("ShaderNodeMixRGB")
                        mix.blend_type = "MULTIPLY"
                        mix.inputs["Fac"].default_value = 1.0
                        mix.inputs["Color2"].default_value = (*rgb, 1.0)
                        material.node_tree.links.remove(link)
                        material.node_tree.links.new(from_socket, mix.inputs["Color1"])
                        material.node_tree.links.new(mix.outputs["Color"], base)
                    except Exception:
                        if not base.links and from_socket is not None:
                            material.node_tree.links.new(from_socket, base)
                else:
                    base.default_value = (*rgb, 1.0)
    return material


def _append_material(mesh, material):
    materials = list(mesh.materials)
    if material in materials:
        return materials.index(material)
    mesh.materials.append(material)
    return len(mesh.materials) - 1


def palm_v2():
    """Bleach only the most exposed existing leaflets, retaining canopy contrast."""
    obj = _require_object("PalmTree")
    mesh = obj.data
    rows, crown = _palm_parts(obj)
    leaf_rows = [row for row in rows if row[2] in {"leaf", "leaf_dark"}]
    if len(leaf_rows) < 80:
        raise ValueError("palm_v2: too few leaflet components to bleach selectively")
    radii = []
    for _component, metrics, _key in leaf_rows:
        radii.append(_horizontal_crown_distance(metrics["center"], crown))
    max_radius = max(radii)
    eligible = []
    for component, metrics, key in leaf_rows:
        center = metrics["center"]
        radius_frac = _horizontal_crown_distance(center, crown) / max(max_radius, 1e-6)
        if radius_frac < 0.68 or center.z < crown.z - 1.25:
            continue
        rel = Vector((center.x - crown.x, center.y - crown.y, 0.0))
        theta = math.atan2(rel.y, rel.x)
        zscore = _clamp((center.z - (crown.z - 1.20)) / 2.2)
        wind = 0.5 + 0.5 * math.cos(theta - 0.25)
        score = 0.58 * radius_frac + 0.27 * zscore + 0.15 * wind
        eligible.append((score, component, metrics, key))
    if len(eligible) < 12:
        raise ValueError("palm_v2: only %d exposed outer leaflets eligible" % len(eligible))
    eligible.sort(key=lambda row: row[0], reverse=True)
    count = min(len(eligible), max(18, int(round(len(leaf_rows) * 0.11))))
    chosen = eligible[:count]
    variants = {}
    for _score, component, _metrics, key in chosen:
        source_index = _metrics["dominant"]
        source = mesh.materials[source_index] if source_index < len(mesh.materials) else None
        if key == "leaf_dark":
            label = "Palm_leaf_dark_sun_tip"
            rgb = (0.30, 0.36, 0.145)
        else:
            label = "Palm_leaf_sun_tip"
            rgb = (0.43, 0.45, 0.18)
        cache_key = (source.name if source else "none", label)
        if cache_key not in variants:
            variants[cache_key] = _copy_tinted_material(source, label, rgb)
        slot = _append_material(mesh, variants[cache_key])
        for poly_index in component["polys"]:
            mesh.polygons[poly_index].material_index = slot
    mesh.update()


# Separate-primitive broadleaf trees ---------------------------------------


def _luminance(rgb):
    return 0.2126 * rgb[0] + 0.7152 * rgb[1] + 0.0722 * rgb[2]


def _material_rgb(material):
    if material is None:
        return (0.0, 0.0, 0.0)
    if material.use_nodes and material.node_tree:
        shader = material.node_tree.nodes.get("Principled BSDF")
        if shader and shader.inputs.get("Base Color"):
            base = shader.inputs["Base Color"]
            if base.is_linked and base.links:
                node = base.links[0].from_node
                if node.type == "MIX_RGB" and node.inputs.get("Color2"):
                    return tuple(node.inputs["Color2"].default_value[:3])
            return tuple(base.default_value[:3])
    return tuple(material.diffuse_color[:3])


def _verify_cc0_bamboo():
    _check_contract("cc0_bamboo")
    obj = _require_object("Bamboo_4")
    if obj.parent is not None or "RootNode" not in bpy.context.scene.objects:
        raise ValueError("cc0_bamboo: expected RootNode and mesh as siblings")
    layer = _color_layer(obj.data)
    low, high, axis = _cc0_frame(obj)
    centers = _bamboo_node_centers(obj, low, high, axis)
    lower = []
    upper = []
    reference = []
    bands = set()
    alpha_low = 1.0
    for _loop, _vertex, _color_index, point, color in _loop_records(obj):
        alpha_low = min(alpha_low, color[3])
        if _horizontal_distance(point, axis) > 0.145:
            continue
        band, weight = _node_weight(point, centers)
        znorm = (point.z - low.z) / max(high.z - low.z, 1e-6)
        lum = _luminance(color[:3])
        if weight > 0.25:
            bands.add(band)
            if znorm < 0.38:
                lower.append(lum)
            else:
                upper.append(lum)
        elif znorm > 0.38:
            reference.append(lum)
    if len(bands) < 4:
        raise ValueError("cc0_bamboo: fewer than four faded node bands survived: %d" % len(bands))
    if len(lower) < 4 or len(upper) < 6 or not reference:
        raise ValueError("cc0_bamboo: not enough culm corners to measure node fade")
    if sum(upper) / len(upper) <= sum(reference) / len(reference) + 0.018:
        raise ValueError("cc0_bamboo: upper faded nodes are not lighter than adjacent culm")
    if sum(lower) / len(lower) > sum(upper) / len(upper) - 0.035:
        raise ValueError("cc0_bamboo: lower flood-stained and upper faded nodes are not separated")
    if alpha_low < 0.95:
        raise ValueError("cc0_bamboo: colour alpha dropped below the source opaque contract")


def _verify_cc0_bambooleaf():
    _check_contract("cc0_bambooleaf")
    obj = _require_object("Bamboo_1")
    if obj.parent is not None or "RootNode" not in bpy.context.scene.objects:
        raise ValueError("cc0_bambooleaf: expected RootNode and mesh as siblings")
    _color_layer(obj.data)
    low, high, axis = _cc0_frame(obj)
    max_radius = max(_horizontal_distance(p, axis) for p in _points(obj))
    sun = []
    shade = []
    alpha_low = 1.0
    for _loop, _vertex, _color_index, point, color in _loop_records(obj):
        alpha_low = min(alpha_low, color[3])
        _tip, sun_w, shade_w, _radial, _znorm = _bambooleaf_terms(point, low, high, axis, max_radius)
        lum = _luminance(color[:3])
        if sun_w > 0.22:
            sun.append(lum)
        if shade_w > 0.22:
            shade.append(lum)
    if len(sun) < 4 or len(shade) < 4:
        raise ValueError("cc0_bambooleaf: sun/shadow tip groups missing after reimport")
    if sum(sun) / len(sun) < sum(shade) / len(shade) + 0.045:
        raise ValueError("cc0_bambooleaf: tip values did not separate after reimport")
    if alpha_low < 0.95:
        raise ValueError("cc0_bambooleaf: alpha was lost from the corner colour contract")
    for material in obj.data.materials:
        if material and getattr(material, "use_backface_culling", False):
            raise ValueError("cc0_bambooleaf: backface culling would open holes in the leaf planes")


def _socket_count(obj, rows, crown):
    sockets = 0
    for component, _metrics, key in rows:
        if key != "rib":
            continue
        close = 0
        for index in component["verts"]:
            point = obj.matrix_world @ obj.data.vertices[index].co
            if _horizontal_crown_distance(point, crown) < 0.30 and abs(point.z - crown.z) < 0.46:
                close += 1
        if close:
            sockets += 1
    return sockets


def _verify_palm_v0():
    _check_contract("palm_v0")
    obj = _require_object("PalmTree")
    rows, crown = _palm_parts(obj)
    if _socket_count(obj, rows, crown) < 8:
        raise ValueError("palm_v0: fewer than eight frond sockets remain at the crown")
    ribs = _rib_metrics(obj, rows, crown)
    rib = min(ribs, key=lambda item: item["droop"])
    leaflets = [item for item in _leaflets_for_rib(obj, rows, rib) if item["frac"] > 0.76]
    if len(leaflets) < 4:
        raise ValueError("palm_v0: terminal low-frond leaflets missing after reimport")
    rib_points = list(rib["points"].values())
    lengths = []
    side_values = []
    direction = _rib_direction(rib)
    side = Vector((-direction.y, direction.x, 0.0))
    for item in leaflets:
        base_ids, tip_ids = _leaf_base_tip_ids(obj, item["component"], rib_points)
        base = sum((obj.matrix_world @ obj.data.vertices[i].co for i in base_ids), Vector((0.0, 0.0, 0.0))) / len(base_ids)
        tip = sum((obj.matrix_world @ obj.data.vertices[i].co for i in tip_ids), Vector((0.0, 0.0, 0.0))) / len(tip_ids)
        lengths.append((tip - base).length)
        rel = tip - rib["base"]
        side_values.append(rel.dot(side))
    if max(lengths) < 0.46:
        raise ValueError("palm_v0: split tip missing; longest terminal leaflet is %.3f m" % max(lengths))
    if max(side_values) - min(side_values) < 0.20:
        raise ValueError("palm_v0: forked terminal leaflets lack lateral separation")


def _verify_palm_v1():
    _check_contract("palm_v1")
    obj = _require_object("PalmTree")
    rows, crown = _palm_parts(obj)
    if _socket_count(obj, rows, crown) < 8:
        raise ValueError("palm_v1: crown sockets detached or missing")
    low_values = []
    high_values = []
    for component, _metrics, key in rows:
        if key not in {"leaf", "leaf_dark", "rib"}:
            continue
        for index in component["verts"]:
            point = obj.matrix_world @ obj.data.vertices[index].co
            rel = Vector((point.x - crown.x, point.y - crown.y, 0.0))
            radius = rel.length
            if radius < 1.45:
                continue
            theta = math.atan2(rel.y, rel.x)
            if _sector_weight(theta, -0.65, 0.55) > 0.15:
                low_values.append(point.z)
            if _sector_weight(theta, 2.35, 0.50) > 0.15:
                high_values.append(point.z)
    if len(low_values) < 30 or len(high_values) < 30:
        raise ValueError("palm_v1: not enough outer canopy vertices in droop sectors")
    difference = sum(high_values) / len(high_values) - sum(low_values) / len(low_values)
    if difference < 0.24:
        raise ValueError("palm_v1: varied droop missing; sector mean separation %.3f m" % difference)


def _material_name_matches(material, label):
    if material is None:
        return False
    name = material.name.lower()
    label = label.lower()
    return name == label or name.startswith(label + ".")


def _verify_palm_v2():
    _check_contract("palm_v2")
    obj = _require_object("PalmTree")
    mesh = obj.data
    rows, _crown = _palm_parts(obj)
    leaf_faces = 0
    tip_faces = 0
    copy_counts = {"Palm_leaf_sun_tip": 0, "Palm_leaf_dark_sun_tip": 0}
    for component, _metrics, key in rows:
        if key not in {"leaf", "leaf_dark"}:
            continue
        leaf_faces += len(component["polys"])
        for poly_index in component["polys"]:
            poly = mesh.polygons[poly_index]
            material = mesh.materials[poly.material_index] if poly.material_index < len(mesh.materials) else None
            for label in copy_counts:
                if _material_name_matches(material, label):
                    copy_counts[label] += 1
                    tip_faces += 1
    if leaf_faces <= 0:
        raise ValueError("palm_v2: no leaf polygons found")
    ratio = tip_faces / leaf_faces
    if ratio < 0.055 or ratio > 0.24:
        raise ValueError("palm_v2: bleached leaflet ratio %.3f outside restrained range" % ratio)
    if min(copy_counts.values()) < 3:
        raise ValueError("palm_v2: one leaf tone lost its sun-tip variant %s" % copy_counts)
    for source_label, copy_label in (("leaf", "Palm_leaf_sun_tip"), ("leaf_dark", "Palm_leaf_dark_sun_tip")):
        source = next((m for m in mesh.materials if _material_name_matches(m, source_label)), None)
        copy = next((m for m in mesh.materials if _material_name_matches(m, copy_label)), None)
        if source is None or copy is None:
            raise ValueError("palm_v2: missing original or copied material %s" % copy_label)
        if _luminance(_material_rgb(copy)) < _luminance(_material_rgb(source)) + 0.035:
            raise ValueError("palm_v2: %s is not visibly lighter than its source" % copy_label)


def verify(stem):
    """Raise on the first specific contract or art failure in a reimported GLB."""
    checks = {
        "cc0_bamboo": _verify_cc0_bamboo,
        "cc0_bambooleaf": _verify_cc0_bambooleaf,
        "palm_v0": _verify_palm_v0,
        "palm_v1": _verify_palm_v1,
        "palm_v2": _verify_palm_v2,
    }
    if stem not in checks:
        raise KeyError("unsupported flora stem %r" % stem)
    checks[stem]()
    _check_uvs_and_images(stem)
    return True


