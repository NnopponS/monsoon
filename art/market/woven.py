"""Fitted reed-market edits for basket and goods_bag.

The stem functions edit the already imported bpy scene in place.  They do not
import, export, render or touch files; art/market/build.py owns those steps.
"""
import math

import bpy
from mathutils import Vector


def _mesh_objects():
    return [o for o in bpy.context.scene.objects if o.type == "MESH"]


def _scene_object(name):
    obj = bpy.context.scene.objects.get(name)
    if obj is None or obj.type != "MESH":
        raise ValueError(f"Missing mesh object: {name}")
    return obj


def _prefixed(objects, stem):
    return [o for o in objects if o.name == stem or o.name.startswith(stem + ".")]


def _points(obj):
    return [obj.matrix_world @ v.co for v in obj.data.vertices]


def _world_bounds(objects):
    pts = [p for obj in objects for p in _points(obj)]
    if not pts:
        raise ValueError("No mesh vertices in scene")
    return (
        Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts))),
        Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts))),
    )


def _object_bounds(obj):
    return _world_bounds([obj])


def _centroid(obj):
    pts = _points(obj)
    return sum(pts, Vector((0.0, 0.0, 0.0))) / len(pts)


def _edit_world(obj, mutate, indices=None):
    matrix = obj.matrix_world.copy()
    inverse = matrix.inverted()
    selected = range(len(obj.data.vertices)) if indices is None else indices
    changed = 0
    for index in selected:
        vertex = obj.data.vertices[index]
        before = matrix @ vertex.co
        after = mutate(before.copy())
        if after != before:
            vertex.co = inverse @ after
            changed += 1
    obj.data.update()
    return changed


def _smoothstep(edge0, edge1, value):
    if edge0 == edge1:
        return 0.0
    t = min(1.0, max(0.0, (value - edge0) / (edge1 - edge0)))
    return t * t * (3.0 - 2.0 * t)


def _angle_distance(a, b):
    return abs((a - b + math.pi) % math.tau - math.pi)


def _single_material(obj, label):
    materials = list(obj.data.materials)
    if len(materials) != 1 or materials[0] is None:
        raise ValueError(f"{label}: expected one material slot on {obj.name}")
    return materials[0]


def _copy_material(source, name, rgb, roughness=None, metallic=None):
    material = bpy.data.materials.get(name)
    if material is None:
        material = source.copy()
        material.name = name
    material.diffuse_color = (*rgb, 1.0)
    if material.use_nodes and material.node_tree:
        shader = material.node_tree.nodes.get("Principled BSDF")
        if shader:
            color = shader.inputs.get("Base Color")
            if color and not color.is_linked:
                color.default_value = (*rgb, 1.0)
            if roughness is not None and shader.inputs.get("Roughness"):
                shader.inputs["Roughness"].default_value = roughness
            if metallic is not None and shader.inputs.get("Metallic"):
                shader.inputs["Metallic"].default_value = metallic
    return material


def _set_single_material(obj, material, label):
    _single_material(obj, label)
    obj.data.materials[0] = material


def _material_color(material):
    if material and material.use_nodes and material.node_tree:
        shader = material.node_tree.nodes.get("Principled BSDF")
        if shader and shader.inputs.get("Base Color"):
            return tuple(shader.inputs["Base Color"].default_value[:3])
    return tuple(material.diffuse_color[:3]) if material else (0.0, 0.0, 0.0)


def _luminance(rgb):
    return 0.2126 * rgb[0] + 0.7152 * rgb[1] + 0.0722 * rgb[2]


def _triangles(obj):
    return sum(max(0, len(poly.vertices) - 2) for poly in obj.data.polygons)


def _require(condition, message):
    if not condition:
        raise ValueError(message)


def _mesh_contract(stem, object_count, vertex_count, triangle_count):
    objects = _mesh_objects()
    _require(len(objects) == object_count,
             f"{stem}: expected {object_count} mesh objects, found {len(objects)}")
    _require(len({o.data.as_pointer() for o in objects}) == object_count,
             f"{stem}: mesh datablock sharing or loss detected")
    vertices = sum(len(o.data.vertices) for o in objects)
    triangles = sum(_triangles(o) for o in objects)
    _require(vertex_count <= vertices <= triangles*3,
             f"{stem}: expected {vertex_count} vertices, found {vertices}")
    _require(triangles == triangle_count,
             f"{stem}: expected {triangle_count} triangles, found {triangles}")
    for obj in objects:
        for row in obj.matrix_world:
            _require(all(math.isfinite(v) for v in row),
                     f"{stem}: non-finite transform on {obj.name}")
    return objects


def _check_uvs_and_images(stem):
    for obj in _mesh_objects():
        for layer in obj.data.uv_layers:
            for uv in layer.data:
                _require(math.isfinite(uv.uv.x) and math.isfinite(uv.uv.y),
                         f"{stem}: corrupt UV on {obj.name}")
    for image in bpy.data.images:
        _require(not (image.source == "FILE" and image.filepath and not image.packed_file),
                 f"{stem}: unpacked or external image after reimport: {image.name}")


def _angular_coverage(obj, bins=12):
    center = _centroid(obj)
    seen = set()
    for p in _points(obj):
        dx, dy = p.x - center.x, p.y - center.y
        if math.hypot(dx, dy) > 1e-6:
            angle = math.atan2(dy, dx)
            seen.add(int(((angle + math.pi) / math.tau) * bins) % bins)
    return len(seen)


def _weave(obj, image):
    mesh = obj.data
    layer = mesh.uv_layers.active or mesh.uv_layers.new()
    for face in mesh.polygons:
        for loop in face.loop_indices:
            p = obj.matrix_world@mesh.vertices[mesh.loops[loop].vertex_index].co
            if abs(face.normal.z)>.7:
                layer.data[loop].uv = ((p.x+p.y)*4+.5,(p.x-p.y)*4+.5)
            else:
                a = math.atan2(p.y,p.x)/math.tau
                layer.data[loop].uv = (a*3, p.z*10)
    material = obj.data.materials[0]
    nodes = material.node_tree.nodes
    texture = nodes.new("ShaderNodeTexImage")
    texture.image = image
    material.node_tree.links.new(texture.outputs["Color"],nodes.get("Principled BSDF").inputs["Base Color"])


def _woven_lid(rim, belly, ribs):
    image = bpy.data.images.new("Split reed",256,256,alpha=False)
    pixels = []
    for y in range(256):
        for x in range(256):
            over = ((x//16+y//16)%2)==0
            u,v = (x%16,y%16) if over else (y%16,x%16)
            tone = (.76+.18*math.sin(math.pi*v/16)+.035*math.sin(u*7))*(.61 if u<2 else 1)
            base = (.9,.72,.45) if over else (.77,.55,.30)
            pixels.extend([c*tone for c in base]+[1])
    image.pixels[:] = pixels
    image.pack()
    belly.data.materials[0] = belly.data.materials[0].copy()
    for obj in (rim,belly):
        _weave(obj,image)
    for rib in ribs:
        center = _centroid(rib)
        angle = math.atan2(center.y,center.x)
        verts = []
        for z,r in ((.006,.037),(.106,.052)):
            for dr,da in ((-.002,-.04),(.001,-.04),(.001,.04),(-.002,.04)):
                v = Vector(((r+dr)*math.cos(angle+da),(r+dr)*math.sin(angle+da),z))
                verts.append(rib.matrix_world.inverted()@v)
        mesh = bpy.data.meshes.new("Rattan rib")
        mesh.from_pydata(verts,[],[(3,2,1,0),(4,5,6,7)]+
                         [(i,(i+1)%4,(i+1)%4+4,i+4) for i in range(4)])
        mesh.materials.append(rib.data.materials[0])
        rib.data = mesh


def basket():
    """Sun-fade the exposed woven rim and ripple it without topology changes."""
    objects = _mesh_objects()
    belly = _scene_object("belly")
    courses = _prefixed(objects, "course")
    ribs = _prefixed(objects, "rib")
    if len(objects) != 15 or len(courses) < 4 or len(ribs) < 3:
        raise ValueError("basket: expected 15 woven belly/course/rib objects")

    ordered = sorted(courses, key=lambda o: _object_bounds(o)[1].z, reverse=True)
    rim, shoulder = _scene_object("rim"), ordered[0]
    rim_source = _single_material(rim, "basket")
    shoulder_source = _single_material(shoulder, "basket")
    sunlit = _copy_material(rim_source, "Sun-faded reed rim", (0.72, 0.57, 0.34), roughness=0.95)
    honeyed = _copy_material(shoulder_source, "Honeyed reed shoulder", (0.56, 0.41, 0.23), roughness=0.93)
    _set_single_material(rim, sunlit, "basket")
    _set_single_material(shoulder, honeyed, "basket")

    target_angle = -math.pi / 2.0
    exposed = sorted(
        ribs,
        key=lambda o: _angle_distance(math.atan2(_centroid(o).y, _centroid(o).x), target_angle),
    )[:2]
    for rib in exposed:
        _set_single_material(rib, honeyed, "basket")

    center = _centroid(rim)

    def worn_circle(p):
        dx, dy = p.x - center.x, p.y - center.y
        radius = math.hypot(dx, dy)
        if radius < 1e-6:
            return p
        angle = math.atan2(dy, dx)
        wave = math.sin(5.0 * angle + 0.55) + 0.45 * math.sin(9.0 * angle - 1.1)
        adjusted = max(0.004, radius + 0.00085 * wave)
        scale = adjusted / radius
        p.x = center.x + dx * scale
        p.y = center.y + dy * scale
        p.z += 0.00045 * math.sin(4.0 * angle - 0.4)
        return p

    if not _edit_world(rim, worn_circle):
        raise ValueError("basket: rim vertices were not fitted")

    low, high = _world_bounds(objects)
    if abs(low.z) > 0.0006 or high.z - low.z > 0.124:
        raise ValueError("basket: base contact or fitted height moved out of contract")
    _woven_lid(rim,belly,ribs)
    if belly not in objects:
        raise ValueError("basket: belly object missing after edit")


def goods_bag():
    """Cinch gathered cloth under the fixed tie while preserving the settled base."""
    objects = _mesh_objects()
    body = _scene_object("body")
    settle = _scene_object("settle")
    neck = _scene_object("neck")
    tie = _scene_object("tie")
    ribs = _prefixed(objects, "rib")
    if len(objects) != 14 or len(ribs) < 5:
        raise ValueError("goods_bag: expected 14 body/settle/neck/tuft/tie/rib objects")

    tie_low, tie_high = _object_bounds(tie)
    tie_center = _centroid(tie)
    body_material = _single_material(body, "goods_bag")
    tie_material = _single_material(tie, "goods_bag")
    dark_tie = _copy_material(tie_material, "Dark tie cord", (0.055, 0.028, 0.014), roughness=0.92)
    neck_shadow = _copy_material(body_material, "Pinched neck shadow", (0.34, 0.22, 0.11), roughness=0.95)
    _set_single_material(tie, dark_tie, "goods_bag")
    _set_single_material(neck, neck_shadow, "goods_bag")

    # The shipped bag is a two-ring taper. Fit actual shoulder loops in
    # world metres before gathering the neck, keeping the named body pivot.
    profile = [(0,.054),(.046,.052),(.058,.047),(.078,.028),(.085,.022),(.092,.015)]
    verts,faces = [],[]
    inverse = body.matrix_world.inverted()
    for row,(z,r) in enumerate(profile):
        for i in range(12):
            a = math.tau*i/12
            verts.append(inverse@Vector((r*math.cos(a),r*math.sin(a),z)))
            if row:
                j = row*12+i
                k = row*12+(i+1)%12
                faces.append((j-12,k-12,k,j))
    faces.extend([tuple(reversed(range(12))),tuple(range(60,72))])
    mesh = bpy.data.meshes.new("Gathered sack")
    mesh.from_pydata(verts,[],faces)
    mesh.materials.append(body_material)
    body.data = mesh
    pinch_depth = 0.030

    def cinch_below_tie(p):
        depth = tie_low.z - p.z
        if depth <= 0.0 or depth > pinch_depth:
            return p
        band = _smoothstep(0.001, 0.006, depth) * math.exp(-((depth - 0.008) / 0.010) ** 2)
        if not band:
            return p
        dx, dy = p.x - tie_center.x, p.y - tie_center.y
        angle = math.atan2(dy, dx)
        gather = 0.130 + 0.034 * math.sin(6.0 * angle + 0.8) + 0.018 * math.cos(11.0 * angle)
        scale = 1.0 - band * gather
        p.x = tie_center.x + dx * scale
        p.y = tie_center.y + dy * scale
        return p

    changed = 0
    for obj in [body, neck] + ribs:
        changed += _edit_world(obj, cinch_below_tie)
    if changed < 8:
        raise ValueError("goods_bag: too few cloth vertices were pinched")

    def flare_above_tie(p):
        depth = p.z - tie_high.z
        if depth <= 0.0:
            return p
        weight = math.exp(-(depth / 0.018) ** 2)
        dx, dy = p.x - tie_center.x, p.y - tie_center.y
        scale = 1.0 + 0.040 * weight
        p.x = tie_center.x + dx * scale
        p.y = tie_center.y + dy * scale
        return p

    _edit_world(neck, flare_above_tie)
    for rib in ribs:
        def seat(p):
            radius = .050 - .016*max(0,(p.z-.046)/.023)
            factor = radius/.043
            p.x *= factor
            p.y *= factor
            return p
        _edit_world(rib,seat)

    low, high = _world_bounds(objects)
    if abs(low.z) > 0.0006 or high.z - low.z > 0.126:
        raise ValueError("goods_bag: settled base or height moved out of contract")



def _verify_basket():
    objects = _mesh_contract("basket", 15, 15*8, 460)
    belly = _scene_object("belly")
    courses = _prefixed(objects, "course")
    ribs = _prefixed(objects, "rib")
    _require(len(courses) >= 4 and len(ribs) >= 3,
             "basket: course or rib names lost on reimport")
    for obj in objects:
        _require(len(obj.data.materials) == 1,
                 f"basket: added primitive/material slot on {obj.name}")
    low, high = _world_bounds(objects)
    _require(abs(low.z) <= 0.0006,
             f"basket: floating or sunken base, min Z {low.z:.5f}")
    _require(0.117 <= high.z - low.z <= 0.124,
             f"basket: unexpected height {high.z - low.z:.5f}")
    _require(0.106 <= high.x - low.x <= 0.118 and 0.108 <= high.y - low.y <= 0.120,
             "basket: rim deformation broke the fitted footprint")
    rim = _scene_object("rim")
    _require(bool(rim.data.uv_layers) and bool(belly.data.uv_layers), "weave UV missing")
    _require(any(i.packed_file for i in bpy.data.images), "packed weave missing")
    _require(rim.data.materials[0].name.startswith("Sun-faded"), "actual lid lost its material")
    _require(_angular_coverage(rim) == 12,
             "basket: rim continuity gap in projected top view")
    _check_uvs_and_images("basket")


def _max_radius_near(obj, z, center):
    pts = _points(obj)
    for window in (0.0015, 0.003, 0.006, 0.012):
        radii = [math.hypot(p.x - center.x, p.y - center.y)
                 for p in pts if abs(p.z - z) <= window]
        if len(radii) >= 3:
            return max(radii)
    return None


def _verify_goods_bag():
    objects = _mesh_contract("goods_bag", 14, 516, 368)
    body = _scene_object("body")
    neck = _scene_object("neck")
    tie = _scene_object("tie")
    _scene_object("settle")
    _scene_object("tuft")
    for obj in objects:
        _require(len(obj.data.materials) == 1,
                 f"goods_bag: added primitive/material slot on {obj.name}")
    low, high = _world_bounds(objects)
    _require(abs(low.z) <= 0.0006,
             f"goods_bag: shifted base contact, min Z {low.z:.5f}")
    _require(0.120 <= high.z - low.z <= 0.126,
             f"goods_bag: unexpected height {high.z - low.z:.5f}")
    tie_low, tie_high = _object_bounds(tie)
    neck_low, neck_high = _object_bounds(neck)
    overlap = min(tie_high.z, neck_high.z) - max(tie_low.z, neck_low.z)
    _require(overlap > 0.0004,
             f"goods_bag: tie detached vertically from neck (overlap {overlap:.5f})")
    tie_center = _centroid(tie)
    neck_center = _centroid(neck)
    horizontal = math.hypot(tie_center.x - neck_center.x, tie_center.y - neck_center.y)
    _require(horizontal < 0.010,
             f"goods_bag: tie shifted horizontally by {horizontal:.5f}")
    body_color = _luminance(_material_color(_single_material(body, "goods_bag")))
    tie_color = _luminance(_material_color(_single_material(tie, "goods_bag")))
    neck_color = _luminance(_material_color(_single_material(neck, "goods_bag")))
    _require(tie_color + 0.08 < body_color,
             f"goods_bag: dark tie contrast missing ({tie_color:.3f} vs {body_color:.3f})")
    _require(neck_color < body_color,
             "goods_bag: pinched neck shadow material missing")

    contact_z = tie_low.z - 0.001
    pinch_z = tie_low.z - 0.008
    lower_z = tie_low.z - 0.028
    r_contact = _max_radius_near(body, contact_z, tie_center)
    r_pinch = _max_radius_near(body, pinch_z, tie_center)
    r_lower = _max_radius_near(body, lower_z, tie_center)
    _require(r_contact and r_pinch and r_lower,
             "goods_bag: insufficient body rings to measure the tied neck")
    fraction = (contact_z - pinch_z) / (contact_z - lower_z)
    linear_radius = r_contact + (r_lower - r_contact) * fraction
    _require(r_pinch < linear_radius * 0.965,
             f"goods_bag: neck is not visibly pinched ({r_pinch:.5f}/{linear_radius:.5f})")
    _check_uvs_and_images("goods_bag")


def verify(stem):
    if stem == "basket":
        _verify_basket()
    elif stem == "goods_bag":
        _verify_goods_bag()
    else:
        raise ValueError(f"Unknown reed stem: {stem}")
