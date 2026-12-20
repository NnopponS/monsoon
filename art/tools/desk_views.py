"""Matched baseline/trial desk placement stills for T34."""
from pathlib import Path
import bpy
from mathutils import Matrix, Quaternion, Vector
import json
import shutil
import subprocess
import tempfile

HERE=Path(__file__).resolve().parent

def add(name, xyz=(0,0,0), yaw=0, rotation=(1,0,0,0)):
    bpy.ops.object.select_all(action='DESELECT')
    bpy.ops.import_scene.gltf(filepath=str(HERE/'exports'/(name+'.glb')))
    mat=Matrix.Translation(xyz) @ Quaternion(rotation).to_matrix().to_4x4() @ Matrix.Rotation(yaw,4,'Z')
    for obj in bpy.context.selected_objects:
        if not obj.parent:
            obj.matrix_world=mat @ obj.matrix_world


def point_camera(cam, location, target, lens):
    cam.location=Vector(location)
    aim=Vector(target)-cam.location
    cam.rotation_euler=aim.to_track_quat('-Z','Y').to_euler()
    cam.data.lens=lens
    cam.data.sensor_width=36
    cam.data.clip_start=.01
    cam.data.clip_end=10


def prepare_render(scene, resolution=(800,400)):
    scene.render.engine='CYCLES'
    scene.cycles.device='CPU'
    scene.cycles.samples=8
    scene.cycles.max_bounces=2
    scene.cycles.use_denoising=True
    scene.render.resolution_x,scene.render.resolution_y=resolution
    scene.render.resolution_percentage=100
    scene.render.image_settings.file_format='PNG'
    scene.world=bpy.data.worlds.new('Desk neutral')
    scene.world.use_nodes=True
    bg=scene.world.node_tree.nodes.get('Background')
    bg.inputs[0].default_value=(0.035,0.045,0.05,1)
    bg.inputs[1].default_value=.32
    # Large soft key from the room side.
    bpy.ops.object.light_add(type='AREA',location=(-.12,-.34,1.35))
    key=bpy.context.object
    key.name='soft_key'
    key.data.energy=24
    key.data.shape='DISK'
    key.data.size=.55
    key.rotation_euler=((Vector((-.22,-.10,.78))-key.location).to_track_quat('-Z','Y').to_euler())
    # Low narrow rake across the desk edge to expose the remaining shadow gap.
    bpy.ops.object.light_add(type='AREA',location=(-.58,-.03,.89))
    rake=bpy.context.object
    rake.name='raking_edge_light'
    rake.data.energy=9
    rake.data.size=.28
    rake.rotation_euler=((Vector((-.25,-.12,.777))-rake.location).to_track_quat('-Z','Y').to_euler())
    bpy.ops.object.camera_add()
    cam=bpy.context.object
    scene.camera=cam
    return cam


def write_sheet(entries, output):
    python=shutil.which('python')
    if not python:
        raise RuntimeError('system python with Pillow not found')
    sheet_script=output.parent/'_desk_fit_sheet.py'
    manifest=output.parent/'_desk_fit_manifest.json'
    manifest.write_text(json.dumps(entries))
    sheet_script.write_text(r'''
import json
from pathlib import Path
from PIL import Image, ImageDraw
here=Path(__file__).resolve().parent
entries=json.loads((here/'_desk_fit_manifest.json').read_text())
w,h=800,400
label=34
sheet=Image.new('RGB',(w*2,h*2+label*3),(24,32,32))
d=ImageDraw.Draw(sheet)
# Column captions.
d.text((12,9),'baseline: floating scene placement',fill=(224,203,160))
d.text((w+12,9),'trial: supported disposable placement',fill=(224,203,160))
positions={
 ('closed',False):(0,label),('closed',True):(w,label),
 ('open',False):(0,label*2+h),('open',True):(w,label*2+h),
}
for entry in entries:
    im=Image.open(entry['file']).convert('RGB')
    if im.size!=(w,h):
        im=im.resize((w,h))
    sheet.paste(im,positions[(entry['state'],entry['trial'])])
row_y=label+h+7
d.text((12,row_y),'closed packet near edge — matched grazing crop',fill=(190,198,190))
d.text((12,label*2+h*2+7),'open packet and two tapes — matched oblique overview',fill=(190,198,190))
sheet.save(here/'desk-fit.png')
print('DESK-FIT-SHEET-OK',sheet.size)
''')
    subprocess.run([python,str(sheet_script)],cwd=str(output.parent),check=True)
    sheet_script.unlink()
    manifest.unlink()


def main():
    output=HERE/'alternatives'/'desk-fit.png'
    output.parent.mkdir(parents=True,exist_ok=True)
    entries=[]
    with tempfile.TemporaryDirectory(prefix='desk-fit-') as tmp:
        tmp=Path(tmp)
        for state in ('closed','open'):
            for trial in (False,True):
                bpy.ops.wm.read_factory_settings(use_empty=True)
                add('room_set')
                xyz=(-.34,-.074,.7746225) if trial else (-.34,-.07,.78)
                q=(.9999373,.01033902,-.00430023,0) if trial else (1,0,0,0)
                add('wet_packet_'+state,xyz,.1396263,q)
                if state=='open':
                    z=.780005 if trial else .781
                    add('fon_cassette',(-.14,-.14,z),-.1919862)
                    add('unlabelled_cassette',(.035,-.15,z),.1570796)
                scene=bpy.context.scene
                cam=prepare_render(scene)
                if state=='closed':
                    point_camera(cam,(-.32,-.39,.814),(-.32,-.14,.785),68)
                    view='edge'
                else:
                    point_camera(cam,(-.27,-.73,1.21),(-.18,-.09,.785),36)
                    view='overview'
                target=tmp/f'{state}-{"trial" if trial else "baseline"}-{view}.png'
                scene.render.filepath=str(target)
                bpy.ops.render.render(write_still=True)
                entries.append({'state':state,'trial':trial,'file':str(target)})
                print('DESK-VIEW-OK',state,'trial' if trial else 'baseline',target.name)
        write_sheet(entries,tmp/'desk-fit.png')
        shutil.copyfile(tmp/'desk-fit.png',output)
    print('DESK-FIT-OK',output)


if __name__=='__main__':
    main()
