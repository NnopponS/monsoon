"""Render the isolated desk group at the opening landscape camera marks."""
from pathlib import Path
import sys
sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).resolve().parent))
from cloth import HERE,bpy,pose,fitted,pivot,offset,Matrix,Vector,radians
from mathutils import Quaternion


def add(name,matrix):
    bpy.ops.object.select_all(action="DESELECT")
    bpy.ops.import_scene.gltf(filepath=str(HERE/name))
    for ob in bpy.context.selected_objects:
        if not ob.parent:
            ob.matrix_world = matrix @ ob.matrix_world


for label,placement in [("before",pose),("after",fitted)]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    add("exports/woven_cloth.glb",offset)
    add("alternatives/reel_recorder.glb",placement)
    plate = Matrix.Translation(pivot) @ Matrix.Rotation(radians(3),4,"Z") @ Matrix.Translation((.09,.079,.11))
    add("exports/owner_mark.glb",placement @ pose.inverted() @ plate)
    marks = [o for o in bpy.context.selected_objects if o.type=="MESH"]
    scene = bpy.context.scene
    scene.world = bpy.data.worlds.new("Studio")
    scene.world.color = (.4,.42,.46)
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 4
    scene.cycles.max_bounces = 2
    scene.cycles.use_denoising = True
    scene.render.resolution_x,scene.render.resolution_y = 960,540
    scene.render.resolution_percentage = 100
    bpy.ops.object.light_add(type="AREA",location=(0,-.25,1.55))
    lamp = bpy.context.object
    lamp.data.energy = 13
    lamp.data.size = .7
    bpy.ops.object.camera_add()
    cam = scene.camera = bpy.context.object
    cam.data.sensor_fit="VERTICAL"
    cam.data.clip_start=.025
    for view,location,target,fov in [
        ("recorder",(.185,-.345,1.169),(.32,.01,.85),34),
        ("portrait",(.185,-.345,1.169),(.32,.01,.85),34),
        ("desk",(-.16,-.666,1.349),(0,0,.81),40)]:
        if "--portrait" in sys.argv and view!="portrait":
            continue
        scene.render.resolution_x,scene.render.resolution_y = (390,844) if view=="portrait" else (960,540)
        aim = Vector(target)
        cam.location = aim + (Vector(location)-aim)*{"portrait":.67*844/390,"recorder":1.1,"desk":1}[view]
        cam.rotation_euler = ((aim-cam.location).to_track_quat("-Z","Y") @ Quaternion((1,0,0),-.07)).to_euler()
        cam.data.angle_y = radians(fov)
        bpy.context.view_layer.update()
        from bpy_extras.object_utils import world_to_camera_view
        coords = [world_to_camera_view(scene,cam,o.matrix_world @ v.co) for o in marks for v in o.data.vertices]
        assert coords and all(0<p.x<1 and 0<p.y<1 and p.z>0 for p in coords)
        print("PLATE",view,label,[(round(min(p[i] for p in coords)*size),round(max(p[i] for p in coords)*size)) for i,size in enumerate((scene.render.resolution_x,scene.render.resolution_y))])
        scene.render.filepath = str(HERE/"alternatives"/f"{view}-{label}.png")
        bpy.ops.render.render(write_still=True)
