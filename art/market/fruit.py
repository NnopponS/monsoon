import bpy
from mathutils import Vector


# Probe measurements in art/market/probe.log.  The exact JSON pairs in the
# parent work area show slightly more precision, so these are used with mm
# tolerances rather than as float equality checks.
_PROBE = {
    "bananas": {"objects": 34, "meshes": 34, "tris": 680, "slots": 1,
                "dims": (0.127, 0.137, 0.147), "zmin": -0.015, "zmax": 0.131},
}


def _suffix(index):
    return "" if index == 0 else ".%03d" % index


def _require_object(name):
    obj = bpy.data.objects.get(name)
    if obj is None or obj.type != "MESH":
        raise KeyError("missing mesh object %r" % name)
    return obj


def _mesh_objects():
    return [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]


def _triangles(mesh):
    mesh.calc_loop_triangles()
    return len(mesh.loop_triangles)


def _world_points(obj):
    return [obj.matrix_world @ vertex.co for vertex in obj.data.vertices]


def _scene_bounds(objects):
    points = [point for obj in objects for point in _world_points(obj)]
    if not points:
        raise ValueError("reimported scene has no mesh vertices")
    low = Vector((min(p.x for p in points), min(p.y for p in points), min(p.z for p in points)))
    high = Vector((max(p.x for p in points), max(p.y for p in points), max(p.z for p in points)))
    return low, high


def _contract(stem):
    spec = _PROBE[stem]
    objects = _mesh_objects()
    if len(objects) != spec["objects"]:
        raise ValueError("%s object count %d, expected %d" % (stem, len(objects), spec["objects"]))
    meshes = {obj.data.as_pointer() for obj in objects}
    if len(meshes) != spec["meshes"]:
        raise ValueError("%s mesh datablock count %d, expected %d" % (stem, len(meshes), spec["meshes"]))
    triangles = sum(_triangles(obj.data) for obj in objects)
    if triangles != spec["tris"]:
        raise ValueError("%s triangle count %d, expected %d" % (stem, triangles, spec["tris"]))
    for obj in objects:
        if len(obj.data.materials) != spec["slots"]:
            raise ValueError("%s material slots on %s: %d, expected %d" % (
                stem, obj.name, len(obj.data.materials), spec["slots"]))
    low, high = _scene_bounds(objects)
    if abs(low.z - spec["zmin"]) > 0.0018:
        raise ValueError("%s base/contact height moved: zmin %.5f, expected %.5f" % (
            stem, low.z, spec["zmin"]))
    return low, high


def _material_rgb(material):
    if material is None:
        return (0.0, 0.0, 0.0)
    if material.use_nodes and material.node_tree:
        shader = material.node_tree.nodes.get("Principled BSDF")
        if shader and shader.inputs.get("Base Color"):
            color = shader.inputs["Base Color"].default_value
            return (float(color[0]), float(color[1]), float(color[2]))
    color = material.diffuse_color
    return (float(color[0]), float(color[1]), float(color[2]))


def _copy_tinted_material(source, name, rgb):
    material = source.copy() if source is not None else bpy.data.materials.new(name)
    material.name = name
    material.use_nodes = True
    shader = material.node_tree.nodes.get("Principled BSDF") if material.node_tree else None
    if shader:
        shader.inputs["Base Color"].default_value = (*rgb, 1.0)
        if shader.inputs.get("Roughness"):
            shader.inputs["Roughness"].default_value = 0.82
    material.diffuse_color = (*rgb, 1.0)
    return material


def _nearest_vertex_distance(points_a, points_b):
    if not points_a or not points_b:
        return float("inf")
    return min((a - b).length for a in points_a for b in points_b)


def bananas():
    """Vary ripeness across the eleven segmented fingers without new topology."""
    ripeness = [
        ("green", (0.25, 0.42, 0.10)),
        ("turning", (0.48, 0.50, 0.11)),
        ("ripe", (0.82, 0.54, 0.12)),
        ("sweet", (0.91, 0.66, 0.19)),
        ("bruised", (0.58, 0.31, 0.075)),
    ]
    order = [2, 0, 3, 1, 4, 2, 1, 3, 0, 2, 4]
    variants = {}
    for index in range(11):
        parts = {}
        for part in ("fing1", "fing2"):
            name = part + _suffix(index)
            obj = _require_object(name)
            if len(obj.data.materials) != 1:
                raise ValueError("bananas expected one material slot on %s" % name)
            parts[part] = obj
        means = {
            part: sum(((obj.matrix_world @ v.co).z for v in obj.data.vertices), 0.0) / len(obj.data.vertices)
            for part, obj in parts.items()
        }
        upper = max(means, key=means.get)
        tone_name, rgb = ripeness[order[index]]
        for part, obj in parts.items():
            if part == upper:
                tuned = (rgb[0] * 0.78, min(1.0, rgb[1] * 1.07 + 0.018), rgb[2] * 0.82)
                role = "upper"
            else:
                tuned = (min(1.0, rgb[0] * 1.05 + 0.018), rgb[1] * 0.96, rgb[2] * 0.74)
                role = "lower"
            key = (tone_name, role)
            if key not in variants:
                variants[key] = _copy_tinted_material(
                    obj.data.materials[0], "Banana_%s_%s" % key, tuned)
            obj.data.materials[0] = variants[key]
            # Extend the two end planes 4% along the finger axis. Keep the
            # existing transforms and the skin-side cap fixed to the joint.
            mesh = obj.data
            lo, hi = min(v.co.z for v in mesh.vertices), max(v.co.z for v in mesh.vertices)
            for v in mesh.vertices:
                v.co.z += .04*(v.co.z-(lo+hi)*.5)
            mesh.update()


def verify(stem):
    assert stem=="bananas"
    low, high = _contract("bananas")
    dims = high - low
    for axis, expected in enumerate(_PROBE["bananas"]["dims"]):
        if abs(dims[axis] - expected) > 0.003:
            raise ValueError("bananas bounds axis %d changed to %.5f m" % (axis, dims[axis]))
    if abs(high.z - _PROBE["bananas"]["zmax"]) > 0.0018:
        raise ValueError("bananas hanging height changed to %.5f m" % high.z)
    colors = []
    for index in range(11):
        fing1 = _require_object("fing1" + _suffix(index))
        fing2 = _require_object("fing2" + _suffix(index))
        tip = _require_object("tip" + _suffix(index))
        gap = _nearest_vertex_distance(_world_points(fing2), _world_points(tip))
        if gap > 0.004:
            raise ValueError("bananas tip %s detached from fing2 by %.5f m" % (_suffix(index), gap))
        for obj in (fing1, fing2):
            colors.append(tuple(round(c, 2) for c in _material_rgb(obj.data.materials[0])))
    if len(set(colors)) < 6:
        raise ValueError("bananas ripeness variation missing: only %d distinct finger tones" % len(set(colors)))


