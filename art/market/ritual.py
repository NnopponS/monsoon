"""In-place offering edits for parent-controlled market GLB builds."""
import math


import bpy
from mathutils import Vector
from produce import pieces


FRONT = Vector((0.0, -1.0, 0.0))


def _require(condition, message):
    if not condition:
        raise ValueError(message)


def _mesh_objects():
    return [o for o in bpy.context.scene.objects if o.type == "MESH"]


def _prefixed_objects(prefix):
    prefix = prefix.lower()
    return sorted(
        [o for o in _mesh_objects()
         if o.name.lower() == prefix or o.name.lower().startswith(prefix + ".")
         or o.name.lower().startswith(prefix + "_")],
        key=lambda o: o.name,
    )


def _world_points(obj):
    return [obj.matrix_world @ v.co for v in obj.data.vertices]


def _points_bounds(points):
    _require(points, "Expected mesh points")
    return (
        Vector((min(p.x for p in points), min(p.y for p in points), min(p.z for p in points))),
        Vector((max(p.x for p in points), max(p.y for p in points), max(p.z for p in points))),
    )


def _bounds_for_objects(objects):
    points = []
    for obj in objects:
        points.extend(_world_points(obj))
    return _points_bounds(points)


def _object_center(obj):
    low, high = _bounds_for_objects([obj])
    return (low + high) * 0.5


def _average_vector(points):
    total = Vector((0.0, 0.0, 0.0))
    for point in points:
        total += point
    return total / len(points)


def _principled(material):
    if material is None or not material.use_nodes or material.node_tree is None:
        return None
    for node in material.node_tree.nodes:
        if node.type == "BSDF_PRINCIPLED":
            return node
    return material.node_tree.nodes.get("Principled BSDF")


def _base_color(material):
    node = _principled(material)
    if node is not None:
        socket = node.inputs.get("Base Color")
        if socket is not None:
            return tuple(socket.default_value)
    if material is not None:
        return tuple(material.diffuse_color)
    return (0.0, 0.0, 0.0, 1.0)


def _set_flat_material(material, rgb, roughness):
    material.use_nodes = True
    material.diffuse_color = (*rgb, 1.0)
    node = _principled(material)
    if node is None:
        return
    color = node.inputs.get("Base Color")
    if color is not None:
        color.default_value = (*rgb, 1.0)
    rough = node.inputs.get("Roughness")
    if rough is not None:
        rough.default_value = roughness
    emission_strength = node.inputs.get("Emission Strength")
    if emission_strength is not None:
        emission_strength.default_value = 0.0
    for emission_name in ("Emission Color", "Emission"):
        emission = node.inputs.get(emission_name)
        if emission is not None:
            emission.default_value = (0.0, 0.0, 0.0, 1.0)


def _variant_material(source, name, rgb, roughness):
    existing = bpy.data.materials.get(name)
    if existing is not None:
        return existing
    material = source.copy() if source is not None else bpy.data.materials.new(name)
    material.name = name
    _set_flat_material(material, rgb, roughness)
    return material


def _first_material(obj, label):
    _require(len(obj.data.materials) and obj.data.materials[0] is not None,
             f"{label} object {obj.name} has no source material")
    return obj.data.materials[0]


def _slot_for(mesh, material):
    for index, existing in enumerate(mesh.materials):
        if existing == material:
            return index
    mesh.materials.append(material)
    return len(mesh.materials) - 1


def _material_index(mesh, needle):
    needle = needle.lower()
    for index, material in enumerate(mesh.materials):
        if material is not None and needle in material.name.lower():
            return index
    return None


def _poly_center(obj, poly):
    center = Vector((0.0, 0.0, 0.0))
    for vertex_index in poly.vertices:
        center += obj.matrix_world @ obj.data.vertices[vertex_index].co
    return center / len(poly.vertices)


def _hash01(x, y, z, salt=0.0):
    value = math.sin(x * 831.71 + y * 617.33 + z * 443.91 + salt * 97.13) * 43758.5453
    return value - math.floor(value)


def _emission_enabled(material):
    node = _principled(material)
    if node is None:
        return False
    strength = node.inputs.get("Emission Strength")
    if strength is not None and strength.default_value > 1e-6:
        return True
    for name in ("Emission Color", "Emission"):
        socket = node.inputs.get(name)
        if socket is not None and sum(socket.default_value[:3]) > 1e-5:
            return strength is None
    return False


def incense():
    objects = _mesh_objects()
    _require(len(objects) == 1, f"incense expects one mesh object, found {len(objects)}")
    obj = objects[0]
    _require(obj.name == "st", f"incense source object must remain st, found {obj.name}")
    mesh = obj.data
    strands = sorted((part for part in pieces(obj) if part[0]=="incense"),key=lambda p:p[2].x)
    tips = sorted((part for part in pieces(obj) if part[0]=="tip"),key=lambda p:p[2].x)
    assert len(strands)==len(tips)==9
    inv = obj.matrix_world.inverted()
    for (_,stick,lo,hi),(_,cap,clo,chi) in zip(strands,tips):
        bottom = _average_vector([p for p in stick.values() if p.z<.01])
        top = _average_vector([p for p in stick.values() if p.z>.11])
        # Keep each cap coaxial with its own bamboo shaft and expose 6 mm of char.
        for i,p in stick.items():
            if p.z>.11:
                mesh.vertices[i].co=inv@(p-(top-bottom)*.052)
        for i,p in cap.items():
            group=[a for a in cap.values() if (a.z>.125)==(p.z>.125)]
            offset=p-_average_vector(group)
            c=bottom.lerp(top,(p.z-bottom.z)/(top.z-bottom.z))
            mesh.vertices[i].co=inv@(c+Vector((offset.x,offset.y,0)))
    mesh.update()
    tip_index = _material_index(mesh, "tip")
    if tip_index is None and len(mesh.materials) >= 3:
        tip_index = 1
    _require(tip_index is not None, "incense tip material slot not found")
    tip_polygons = [p for p in mesh.polygons if p.material_index == tip_index]
    _require(tip_polygons, "incense tip material has no faces")

    tip_vertex_ids = sorted({i for p in tip_polygons for i in p.vertices})
    tip_z = [(obj.matrix_world @ mesh.vertices[i].co).z for i in tip_vertex_ids]
    low_z, high_z = min(tip_z), max(tip_z)
    span_z = high_z - low_z
    _require(span_z > 0.004, "incense tip span is too small to identify caps")

    caplike = []
    planar_tolerance = max(0.0008, span_z * 0.18)
    for poly in tip_polygons:
        z_values = [(obj.matrix_world @ mesh.vertices[i].co).z for i in poly.vertices]
        if max(z_values) - min(z_values) <= planar_tolerance:
            caplike.append((sum(z_values) / len(z_values), poly))
    _require(len(caplike) >= 6, "incense end caps were not identified")
    caplike.sort(key=lambda item: item[0])
    upper_caps = caplike[len(caplike) // 2:]

    tip_material = mesh.materials[tip_index]
    ash_material = _variant_material(tip_material, "ash_tip", (0.58, 0.55, 0.46), 1.0)
    ash_index = _slot_for(mesh, ash_material)
    _set_flat_material(tip_material, (0.075, 0.032, 0.018), 0.96)
    for _, poly in upper_caps:
        poly.material_index = ash_index

    terminal_cut = high_z - min(0.0032, span_z * 0.20)
    inverse = obj.matrix_world.inverted()
    moved = 0
    for vertex_index in tip_vertex_ids:
        vertex = mesh.vertices[vertex_index]
        point = obj.matrix_world @ vertex.co
        if point.z < terminal_cut:
            continue
        h1 = _hash01(point.x, point.y, point.z, 1.0)
        h2 = _hash01(point.x, point.y, point.z, 2.0)
        h3 = _hash01(point.x, point.y, point.z, 3.0)
        point.x += (h1 - 0.5) * 0.00042
        point.y += (h2 - 0.5) * 0.00042
        point.z -= 0.00018 + h3 * 0.00042
        vertex.co = inverse @ point
        moved += 1
    _require(moved >= 9, "incense terminal vertices were not found")
    mesh.update()


def _outward_angle(obj, garland_center):
    center = _object_center(obj)
    dx, dy = center.x - garland_center.x, center.y - garland_center.y
    if dx * dx + dy * dy < 0.000004:
        return 0.0
    return math.atan2(dy, dx)


def _flower_center_and_radius(obj):
    points = _world_points(obj)
    low, high = _points_bounds(points)
    center = (low + high) * 0.5
    radius = max((Vector((p.x - center.x, p.y - center.y, 0.0)).length for p in points), default=0.0)
    return center, radius, low, high


def _scallop_flower(obj, outward, petals, amplitude, lift):
    mesh = obj.data
    inverse = obj.matrix_world.inverted()
    center, radius, _, _ = _flower_center_and_radius(obj)
    _require(radius > 0.001, f"Flower mesh {obj.name} is too small to scallop")
    for vertex in mesh.vertices:
        point = obj.matrix_world @ vertex.co
        dx, dy = point.x - center.x, point.y - center.y
        radial = math.sqrt(dx * dx + dy * dy) / radius
        if radial <= 0.001:
            continue
        angle = math.atan2(dy, dx)
        wave = math.cos(petals * (angle - outward))
        scale = 1.0 + amplitude * wave * radial ** 0.75
        scale = max(0.82, min(1.15, scale))
        upper = max(0.0, point.z - center.z) / max(radius, 0.001)
        point.x = center.x + dx * scale
        point.y = center.y + dy * scale
        point.z += lift * radius * max(0.0, wave) * radial * upper
        vertex.co = inverse @ point
    mesh.update()


def _assign_petals(obj, outward, petals, base_material, light_material, shadow_material):
    mesh = obj.data
    center, radius, _, _ = _flower_center_and_radius(obj)
    base_index = _slot_for(mesh, base_material)
    light_index = _slot_for(mesh, light_material)
    shadow_index = _slot_for(mesh, shadow_material)
    for poly in mesh.polygons:
        point = _poly_center(obj, poly)
        dx, dy = point.x - center.x, point.y - center.y
        radial = math.sqrt(dx * dx + dy * dy) / max(radius, 0.001)
        if radial < 0.36:
            poly.material_index = base_index
            continue
        wave = math.cos(petals * (math.atan2(dy, dx) - outward))
        if wave > 0.18:
            poly.material_index = light_index
        elif wave < -0.18:
            poly.material_index = shadow_index
        else:
            poly.material_index = base_index
    mesh.update()


def _bake_petals(obj):
    mesh = obj.data
    colors = mesh.color_attributes.new(name="Petals",type="BYTE_COLOR",domain="CORNER")
    for face in mesh.polygons:
        rgb = _base_color(mesh.materials[face.material_index])[:3]
        for loop in face.loop_indices:
            colors.data[loop].color = (*rgb,1)
        face.material_index = 0
    # glTF multiplies COLOR_0 with the base colour. Use one white base for
    # every shaded bud so petals do not add material primitives.
    mat = bpy.data.materials.get("Painted buds")
    if mat is None:
        mat = bpy.data.materials.new("Painted buds")
        mat.use_nodes = True
        color = mat.node_tree.nodes.new("ShaderNodeVertexColor")
        color.layer_name="Petals"
        mat.node_tree.links.new(color.outputs["Color"],mat.node_tree.nodes.get("Principled BSDF").inputs["Base Color"])
    mesh.materials.clear()
    mesh.materials.append(mat)


def flowers():
    objects = _mesh_objects()
    _require(len(objects) == 43, f"flowers expects 43 mesh objects, found {len(objects)}")
    buds = _prefixed_objects("bud")
    marigolds = _prefixed_objects("mari")
    _require(buds, "flowers bud objects not found")
    _require(marigolds, "flowers marigold objects not found")

    for tail in _prefixed_objects("tail"):
        inv=tail.matrix_world.inverted()
        for v in tail.data.vertices:
            p=tail.matrix_world@v.co
            v.co=inv@Vector((p.x,-.086+p.z,(p.y+.0898)*.34))
        tail.data.update()
    flower_objects = buds + marigolds
    centres = [_object_center(obj) for obj in flower_objects]
    garland_center = _average_vector(centres)
    jasmine_base = _first_material(buds[0], "jasmine")
    marigold_base = _first_material(marigolds[0], "marigold")
    jasmine_light = _variant_material(jasmine_base, "jasmine_petal_light", (0.98, 0.94, 0.78), 0.82)
    jasmine_shadow = _variant_material(jasmine_base, "jasmine_petal_shadow", (0.48, 0.52, 0.39), 0.9)
    marigold_light = _variant_material(marigold_base, "marigold_petal_light", (0.95, 0.68, 0.16), 0.78)
    marigold_shadow = _variant_material(marigold_base, "marigold_petal_shadow", (0.48, 0.22, 0.045), 0.86)

    for obj in buds:
        outward = _outward_angle(obj, garland_center)
        _scallop_flower(obj, outward, 5, 0.105, 0.11)
        _assign_petals(obj, outward, 5, jasmine_base, jasmine_light, jasmine_shadow)
        _bake_petals(obj)
    for obj in marigolds:
        outward = _outward_angle(obj, garland_center)
        _scallop_flower(obj, outward, 7, 0.072, 0.07)
        _assign_petals(obj, outward, 7, marigold_base, marigold_light, marigold_shadow)
        _bake_petals(obj)


def _brightness(material):
    return sum(_base_color(material)[:3])


def _verify_incense():
    objects = _mesh_objects()
    _require(len(objects) == 1, f"incense reimport has {len(objects)} mesh objects, expected 1")
    obj = objects[0]
    _require(obj.name == "st", f"incense object renamed: {obj.name}")
    mesh = obj.data
    _require(len(mesh.uv_layers), "incense UV layer missing after reimport")
    tip_index = _material_index(mesh, "tip")
    ash_index = _material_index(mesh, "ash_tip")
    _require(tip_index is not None, "incense original tip material missing")
    _require(ash_index is not None, "incense ash_tip material missing")
    ash_faces = [p for p in mesh.polygons if p.material_index == ash_index]
    _require(len(ash_faces) >= 9, f"incense ash cap faces absent: {len(ash_faces)}")

    tip_vertex_ids = sorted({i for p in mesh.polygons if p.material_index in (tip_index, ash_index) for i in p.vertices})
    tip_z = [(obj.matrix_world @ mesh.vertices[i].co).z for i in tip_vertex_ids]
    low_tip, high_tip = min(tip_z), max(tip_z)
    middle = low_tip + (high_tip - low_tip) * 0.5
    upper = 0
    for poly in ash_faces:
        z_values = [(obj.matrix_world @ mesh.vertices[i].co).z for i in poly.vertices]
        upper += sum(z_values) / len(z_values) >= middle
    _require(upper >= math.ceil(len(ash_faces) * 0.8), "incense ash material is not concentrated on upper tips")

    low, high = _bounds_for_objects([obj])
    _require(abs(low.z) <= 0.0001, f"incense base moved: {low.z:.6f}")
    _require(0.1305 <= high.z <= 0.1345, f"incense tip height unreadable or stretched: {high.z:.6f}")
    _require(_brightness(mesh.materials[ash_index]) > _brightness(mesh.materials[tip_index]) * 1.8,
             "incense ash is not visibly brighter than charred tip")
    for material in mesh.materials:
        if material is None:
            continue
        _require("flame" not in material.name.lower(), "incense flame material was added")
        _require(not _emission_enabled(material), "incense emission/flame state was baked")
    _require(not any(o.type in {"LIGHT", "EMPTY"} and "flame" in o.name.lower() for o in bpy.context.scene.objects),
             "incense flame object was added")


def _radial_scallop_ratio(obj):
    center, radius, _, _ = _flower_center_and_radius(obj)
    if radius <= 0.0:
        return 1.0
    samples = []
    for point in _world_points(obj):
        radial = math.sqrt((point.x - center.x) ** 2 + (point.y - center.y) ** 2) / radius
        if radial > 0.55:
            samples.append(radial)
    if len(samples) < 3 or min(samples) <= 0.0:
        return 1.0
    return max(samples) / min(samples)


def _verify_flowers():
    objects = _mesh_objects()
    _require(len(objects) == 43, f"flowers reimport has {len(objects)} mesh objects, expected 43")
    buds = _prefixed_objects("bud")
    marigolds = _prefixed_objects("mari")
    _require(buds, "flowers bud objects missing")
    _require(len(marigolds) >= 2, "flowers marigold focal accents missing or collapsed")
    flower_objects = buds + marigolds

    missing_uv = [o.name for o in flower_objects if not len(o.data.uv_layers)]
    _require(not missing_uv, "flowers UV layers missing on: " + ", ".join(missing_uv[:4]))

    low, high = _bounds_for_objects(objects)
    dimensions = high - low
    centre = (low + high) * 0.5
    _require(abs(centre.x - 0.003) <= 0.004, f"flowers X centre drifted: {centre.x:.6f}")
    _require(abs(centre.y + 0.044) <= 0.005, f"flowers Y centre drifted: {centre.y:.6f}")
    _require(0.132 <= dimensions.x <= 0.151, f"flowers X footprint changed: {dimensions.x:.6f}")
    _require(0.222 <= dimensions.y <= 0.243, f"flowers Y footprint changed: {dimensions.y:.6f}")
    for tail in _prefixed_objects("tail"):
        lo,hi=_bounds_for_objects([tail])
        assert hi.y>-.053 and lo.y<-.116 and hi.z-lo.z<.005
    assert -.021<low.z<-.012

    scalloped = 0
    contrasts = 0
    for obj in flower_objects:
        mesh = obj.data
        assert len(mesh.materials)==1 and len(mesh.color_attributes)
        values = [sum(v.color[:3]) for v in mesh.color_attributes[0].data]
        contrasts += max(values)-min(values)>.05
        scalloped += _radial_scallop_ratio(obj)>=1.018
    assert contrasts>=len(flower_objects)//2, (contrasts,len(flower_objects),values[:6])
    _require(scalloped >= max(3, int(math.ceil(len(flower_objects) * 0.55))),
             f"flowers petal silhouette unchanged on most meshes: {scalloped}")

    mari_centres = [_object_center(o) for o in marigolds]
    xy_pairs = [((b.x - a.x) ** 2 + (b.y - a.y) ** 2) ** 0.5
                for i, a in enumerate(mari_centres) for b in mari_centres[i + 1:]]
    flat_spread = max(xy_pairs, default=0.0)
    _require(flat_spread >= 0.045, f"flowers marigold focal spread collapsed: {flat_spread:.6f}")



def kite():
    # The old sail sat in XY while the spine and bows hang in XZ.
    paper = bpy.data.objects["paper_top"]
    top, right, foot, left = (0,0,.214),(.17,.01,.004),(0,0,-.215),(-.17,.01,.004)
    center = (0,-.018,.004)
    pts = [top,right,foot,left,center]
    triangles = [(4,1,0),(4,2,1),(4,3,2),(4,0,3)]
    # Rice-paper mend on the left upper panel, flush with its camber.
    for x,z in [(-.086,.042),(-.041,.045),(-.039,.063),(-.081,.067)]:
        u,v = -x/.17,(z-.004)/.21
        pts.append((x,.01*u-.018*(1-u-v)-.0007,z))
    mesh = bpy.data.meshes.new("Diamond sail")
    inv = paper.matrix_world.inverted()
    mesh.from_pydata([inv@Vector(p) for p in pts],[],triangles+[(5,6,7,8)])
    uv = mesh.uv_layers.new()
    for loop in mesh.loops:
        x,_,z=pts[loop.vertex_index]
        uv.data[loop.index].uv=(x/.34+.5,z/.43+.5)
    for label,rgb in (("Rice paper",(.83,.61,.33)),("Faded oxide",(.55,.067,.032)),
                      ("Canal dye",(.03,.21,.195)),("Paper mend",(.97,.84,.57))):
        material = bpy.data.materials.new(label)
        material.use_nodes = True
        material.use_backface_culling = False
        _set_flat_material(material,rgb,.85)
        mesh.materials.append(material)
    for face,slot in zip(mesh.polygons,[1,0,2,0,3]):
        face.material_index=slot
    paper.data=mesh
    # Preserve each imported node and refit the string mesh between world endpoints.
    def cord(obj,a,b):
        pts=_world_points(obj)
        lo,hi=_points_bounds(pts)
        inv=obj.matrix_world.inverted()
        for vertex,p in zip(obj.data.vertices,pts):
            t=(p.z-lo.z)/(hi.z-lo.z)
            offset=Vector((p.x-(lo.x+hi.x)/2,p.y-(lo.y+hi.y)/2,0))
            vertex.co=inv@(Vector(a).lerp(Vector(b),t)+offset)
        obj.data.update()
    for edge,(a,b) in zip(_prefixed_objects("edge"),[(right,top),(foot,right),(foot,left),(left,top)]):
        cord(edge,a,b)
    cord(bpy.data.objects["bridle"],center,(0,0,.145))
    cord(bpy.data.objects["spine"],foot,top)
    for obj in _prefixed_objects("bowl")+_prefixed_objects("bowr"):
        for vertex in obj.data.vertices:
            pt=obj.matrix_world@vertex.co
            pt.x-=math.copysign(.003,pt.x)
            vertex.co=obj.matrix_world.inverted()@pt


def verify(stem):
    if stem=="incense":
        return _verify_incense()
    if stem=="flowers":
        return _verify_flowers()
    assert stem=="kite"
    paper=bpy.data.objects["paper_top"]
    pts=_world_points(paper)
    assert min(p.z for p in pts)<-.214 and max(p.z for p in pts)>.213
    assert max(abs(p.y) for p in pts)<.02
    assert sum(p.material_index==3 for p in paper.data.polygons)==2
    for f in paper.data.polygons:
        a,b,c=[pts[i] for i in f.vertices]
        assert (b-a).cross(c-a).normalized().y<-.9
    tail=_world_points(bpy.data.objects["tailstring"])
    assert min((p-Vector((0,0,-.215))).length for p in tail)<.002


