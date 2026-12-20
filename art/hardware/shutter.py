"""Review assembly. All input positions and dimensions are Godot slot-local metres."""
import sys
from pathlib import Path
from math import pi
import bpy
from mathutils import Matrix, Vector

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(HERE.parent))
from compare import capture
from check_models import glb, stats


def xyz(p):
    x, y, z = p
    return Vector((x, -z, y))


def attach(obj, name, parent, position):
    obj.name = name
    obj.parent = parent
    obj.location = xyz(position)
    return obj


def node(name, parent=None, position=(0, 0, 0), data=None):
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    return attach(obj, name, parent, position)


def surface(name, color, metal=.3, rough=.62):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Metallic"].default_value = metal
    shader.inputs["Roughness"].default_value = rough
    return mat


def block(parent, name, pos, size, mat, bevel=.003):
    bpy.ops.mesh.primitive_cube_add(size=1)
    obj = attach(bpy.context.object, name, parent, pos)
    obj.data.transform(Matrix.Diagonal((*map(abs, xyz(size)), 1)))
    obj.data.materials.append(mat)
    if bevel:
        mod = obj.modifiers.new("Soft edges", "BEVEL")
        mod.width = bevel
        mod.segments = 1
    return obj


def pin(parent, name, pos, radius, length, mat, axis="z"):
    bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=radius, depth=length)
    obj = attach(bpy.context.object, name, parent, pos)
    if axis == "z":
        obj.rotation_euler.x = pi/2
    elif axis == "x":
        obj.rotation_euler.y = pi/2
    obj.data.materials.append(mat)
    return obj


def folded_slat():
    # Folded hems catch light on both long edges. All 18 slats instance one mesh.
    profile = [(-.041,-.028),(-.035,-.0345),(.029,-.0345),(.041,-.026),
               (.041,.023),(.031,.0345),(-.033,.0345),(-.041,.027)]
    verts = [(x,y,z) for x in (-1.7,1.7) for y,z in profile]
    faces = [tuple(reversed(range(8))), tuple(range(8,16))]
    for i in range(8):
        j = (i+1)%8
        faces.append((i,j,j+8,i+8))
    mesh = bpy.data.meshes.new("Folded zinc")
    mesh.from_pydata(verts, [], faces)
    for mat in (green, edge, oxide):
        mesh.materials.append(mat)
    for i in (2,8):
        mesh.polygons[i].material_index = 1
    mesh.polygons[3].material_index = 2
    return mesh


def assemble():
    root = node("EntranceSlot")
    leaf = node("OperatingMarketShutter", root, (0,2.74,0))
    slat = folded_slat()
    for i in range(18):
        node(f"Slat_{i:02}", leaf, (0,-.08-i*.136,0), slat)
    block(leaf, "BottomRail", (0,-2.48,0), (3.41,.11,.11), wood, .008)
    block(root, "Header", (0,2.84,0), (3.69,.22,.30), iron, .012)
    block(root, "RainLip", (0,2.766,.156), (3.68,.022,.022), edge)
    for side in (-1,1):
        x = side*1.75
        block(root, "Jamb", (x,1.45,0), (.12,2.9,.15), iron)
        block(root, "TidePlate", (x,.58,.12), (.17,.23,.07), oxide)
        block(leaf, "Rib", (side*.73,-1.25,-.02), (.035,2.47,.028), edge)
        for i in (0, 5, 11, 17):
            pin(leaf, "RibStud", (side*.73,-.08-i*.136,.043), .009,.008,edge)
    block(root,"GateJambTimber",(1.731,1.22,.085),(.185,2.46,.10),wood)
    node("JambKeeperPlate",root,(1.61,1.01,.156))
    block(root,"KeeperSpine",(1.643,1.01,.155),(.049,.178,.044),edge)
    for s in (-1,1):
        block(root,"KeeperWing",(1.5855,1.01+s*.054,.156),(.066,.070,.038),edge)
    block(root,"KeeperShim",(1.65,1.01,.134),(.028,.161,.008),wood)
    for sign in (-1,1):
        pin(root,"KeeperRivet",(1.63,1.01+sign*.064,.188),.01,.012,edge)
        block(root,"KeeperLip",(1.58,1.01+sign*.024,.171),(.072,.011,.069),iron)
    block(root,"KeeperFace",(1.58,1.01,.204),(.072,.057,.009),iron)
    plate = node("GateHardware",leaf,(1.32,-1.73,0))
    block(plate,"GateStave",(.116,.237,.020),(.173,1.01,.040),iron)
    block(plate,"LockStandOff",(.116,0,.061),(.152,.096,.046),iron)
    block(plate,"ForgedPlate",(.054,0,.102),(.326,.113,.041),iron)
    block(plate,"PolishedUpperRim",(.054,.053,.124),(.302,.009,.010),edge)
    block(plate,"LowerOxideSeam",(.054,-.058,.103),(.299,.008,.012),oxide)
    for x in (-.08,.196):
        for y in (-.037,.037):
            pin(plate,"PlateRivet",(x,y,.126),.009,.014,edge)
    for x in (-.055,.177):
        for s in (-1,1):
            block(plate,"GuideLip",(x,.025*s,.149),(.035,.013,.05),edge)
        block(plate,"BoltGuide",(x,0,.176),(.035,.064,.01),edge)
    bolt = node("FieldSlidingBolt",plate)
    pin(bolt,"SlidingBoltRod",(.0905,0,.153),.014,.301,edge,"x")
    pin(bolt,"HandForgedTongue",(.2645,0,.153),.015,.047,brass,"x")
    node("FieldGripCenter",bolt,(.004,-.039,.204))
    grip = node("ForgedPull",bolt)
    previous = set(bpy.context.scene.objects)
    bpy.ops.import_scene.gltf(filepath=str(HERE.parent/"tools/exports/forge_pull.glb"))
    for obj in set(bpy.context.scene.objects)-previous:
        if obj.parent is None:
            obj.parent = grip
    block(root,"HoodBracket",(1.648,2.06,.146),(.078,.132,.036),iron)
    block(root,"LampStem",(1.56,1.969,.292),(.052,.067,.058),brass)
    block(root,"FixtureBackplate",(1.56,2.06,.147),(.172,.19,.058),iron)
    block(root,"RainHood",(1.56,2.016,.254),(.196,.032,.218),green)
    pin(root,"ShieldedLens",(1.56,1.946,.292),.063,.068,brass,"y")
    pin(root,"OpalGlass",(1.56,1.8975,.292),.052,.029,opal,"y")


def verify():
    objects = bpy.context.scene.objects
    leaf = objects["OperatingMarketShutter"]
    bolt = objects["FieldSlidingBolt"]
    grip = objects["FieldGripCenter"]
    slats = [o for o in objects if o.name.startswith("Slat_")]
    assert len(slats) == 18 and all(o.parent == leaf for o in slats)
    assert len({o.data for o in slats}) == 1
    for i in range(18):
        obj = objects[f"Slat_{i:02}"]
        assert abs(obj.location.z+.08+i*.136) < 1e-5
    assert (grip.matrix_world.translation-xyz((1.324,.971,.204))).length < 1e-5
    # The tongue has a 15 mm radius. Test actual fixed pieces in the path.
    for obj in objects:
        if obj.type != "MESH" or not obj.name.startswith(("Keeper", "JambKeeper")):
            continue
        corners = [obj.matrix_world @ Vector(c) for c in obj.bound_box]
        lo, hi = Vector(map(min,zip(*corners))), Vector(map(max,zip(*corners)))
        assert (lo.x > 1.608 or hi.x < 1.434 or lo.y > -.138 or hi.y < -.168
                or lo.z > 1.025 or hi.z < .995), obj.name
    bolt.location.x -= .127
    bpy.context.view_layer.update()
    assert abs(grip.matrix_world.translation.x-1.197) < 1e-5
    assert objects["HandForgedTongue"].matrix_world.translation.x+.0235 < 1.544
    for scale in (.31,.075,1):
        leaf.scale.z = scale
        bpy.context.view_layer.update()
        assert abs(objects["BottomRail"].matrix_world.translation.z-(2.74-2.48*scale)) < 1e-5
        assert abs(objects["JambKeeperPlate"].matrix_world.translation.z-1.01) < 1e-5
    bolt.location.x = 0
    bpy.context.view_layer.update()


if __name__ == "__main__":
    master = HERE/"masters/entrance.blend"
    target = HERE/"exports/entrance.glb"
    for path in (master,target):
        path.parent.mkdir(exist_ok=True)
        if path.exists():
            raise FileExistsError(path)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    green = surface("Canal paint",(.055,.146,.129))
    iron = surface("Iron",(.043,.068,.062),.57)
    edge = surface("Worn zinc",(.31,.35,.29),.56,.43)
    oxide = surface("Old oxide",(.27,.094,.04))
    brass = surface("Brass",(.41,.24,.085),.54)
    wood = surface("Wet teak",(.138,.069,.037),0,.91)
    opal = surface("Unlit opal",(.92,.69,.32),0)
    assemble()
    bpy.context.view_layer.update()
    verify()
    bpy.ops.wm.save_as_mainfile(filepath=str(master))
    bpy.ops.export_scene.gltf(filepath=str(target), export_format="GLB")
    capture(target, (.24,-1,.16), HERE/"preview.png")
    verify()
    capture(target, (-.28,-1,.22), HERE/"latch.png", (xyz((1.42,1.01,.16)),.66))
    print("Verified",stats(glb(target)))

