"""Rebuild transparent eight-direction character sheets with Blender (no add-ons).
Usage: blender -b --factory-startup --python tools/render_mixamo.py -- --source DIR
The source directory contains koylu.glb and the user-supplied Mixamo FBX files.
"""
import bpy, pathlib, math, json, sys, argparse
import numpy as np
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view

p=argparse.ArgumentParser()
p.add_argument('--source',default=str(pathlib.Path.home()/'Downloads'))
p.add_argument('--preview',action='store_true')
p.add_argument('--only',default='')
args=p.parse_args(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [])
root=pathlib.Path(__file__).resolve().parents[1]
out=root/'assets/characters/founder_mixamo'
out.mkdir(parents=True,exist_ok=True)
scratch=root/'.test-runs/mixamo-render'
scratch.mkdir(parents=True,exist_ok=True)
# Clip names describe the inspected pose, not just the original filename.
clips={
 'walk':('Walking (2)',32,True), 'idle':('Breathing Idle (1)',32,True),
 'sit_down':('Sitting',16,False), 'chair_idle':('Sitting Idle',12,True),
 'floor_idle':('Sitting Idle (1)',12,True), 'stand_up':('Standing Up',16,False),
 'stand_up_alt':('Stand Up',16,False), 'chair_talk':('Sitting Talking',16,True),
 'talk':('Talking',12,True), 'argue':('Standing Arguing',16,True),
 'carry_walk':('Holding Walk',32,True), 'walk_alt':('Walking (3)',32,True),
 'pickup':('Picking Up',16,False), 'backward':('Walking Backward',32,True),
}
manifest={'cell':128,'directions':['down','left','right','up','down_right','down_left','up_right','up_left'],'clips':{}}
for key,(filename,count,loop) in clips.items():
    if args.only and key not in args.only.split(','): continue
    if args.preview and key not in ['idle','chair_idle','floor_idle','sit_down']: continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(pathlib.Path(args.source)/'koylu.glb'))
    source=next(o for o in bpy.data.objects if o.type=='MESH')
    materials=list(source.data.materials)
    source.hide_render=True
    bpy.ops.import_scene.fbx(filepath=str(pathlib.Path(args.source)/(filename+'.fbx')))
    mesh=next(o for o in bpy.data.objects if o.type=='MESH' and o!=source)
    mesh.data.materials.clear()
    for material in materials:
        mesh.data.materials.append(material)
        # Workbench texture mode uses the active base-color image.
        for node in material.node_tree.nodes:
            if node.type=='TEX_IMAGE' and node.image and node.image.name.startswith('Image_0'):
                material.node_tree.nodes.active=node
    arm=next(o for o in bpy.data.objects if o.type=='ARMATURE')
    action=arm.animation_data.action
    start,end=map(float,action.frame_range)
    scene=bpy.context.scene
    scene.render.engine='BLENDER_WORKBENCH'
    scene.render.resolution_x=128;scene.render.resolution_y=128;scene.render.resolution_percentage=100
    scene.render.film_transparent=True
    scene.render.image_settings.file_format='PNG';scene.render.image_settings.color_mode='RGBA'
    # The source texture already has painted lighting; avoid doubling its shadows.
    scene.display.shading.light='FLAT'
    scene.display.shading.color_type='TEXTURE'
    scene.display.shading.show_shadows=False
    scene.display.shading.show_cavity=False
    scene.display.shading.cavity_type='BOTH'
    scene.display.shading.show_specular_highlight=False
    scene.display.render_aa='16'
    scene.view_settings.view_transform='Standard'
    scene.view_settings.look='Medium High Contrast'
    scene.view_settings.exposure=0.6
    camera_data=bpy.data.cameras.new('SpriteCamera'); camera=bpy.data.objects.new('SpriteCamera',camera_data)
    scene.collection.objects.link(camera);scene.camera=camera
    camera_data.type='ORTHO';camera_data.ortho_scale=1.36
    count=1 if args.preview else count
    pixels=np.zeros((128*8,128*count,4),dtype=np.float32)
    anchors=[]
    # Front of imported Mixamo mesh faces -Y; row order matches the Godot game.
    for row,angle in enumerate([0,math.pi/2,-math.pi/2,math.pi,-math.pi/4,math.pi/4,-3*math.pi/4,3*math.pi/4]):
        target=Vector((0,0,0.49))
        camera.location=target+Vector((math.sin(angle)*3,-math.cos(angle)*3,1.6))
        camera.rotation_euler=(target-camera.location).to_track_quat('-Z','Y').to_euler()
        rowanchors=[]
        for col in range(count):
            frame=start+(end-start)*(0.5 if args.preview else col/(count if loop else max(1,count-1)))
            scene.frame_set(int(frame),subframe=frame-int(frame))
            hips=next(b for b in arm.pose.bones if b.name.endswith('Hips'))
            # Remove lateral root motion, preserve vertical movement and body proportions.
            arm.location=Vector((0,0,0));bpy.context.view_layer.update()
            hip=arm.matrix_world@hips.head
            arm.location.x=-hip.x;arm.location.y=-hip.y
            bpy.context.view_layer.update()
            projected=world_to_camera_view(scene,camera,arm.matrix_world@hips.head)
            ground=world_to_camera_view(scene,camera,Vector((0,0,0)))
            rowanchors.append({'hips':[round(projected.x*128,2),round((1-projected.y)*128,2)],'feet':[round(ground.x*128,2),round((1-ground.y)*128,2)]})
            temp=scratch/'render_tmp.png'
            scene.render.filepath=str(temp)
            bpy.ops.render.render(write_still=True)
            im=bpy.data.images.load(str(temp),check_existing=False)
            buf=np.empty(128*128*4,dtype=np.float32);im.pixels.foreach_get(buf)
            pixels[(7-row)*128:(8-row)*128,col*128:(col+1)*128,:]=buf.reshape(128,128,4)
            bpy.data.images.remove(im)
        anchors.append(rowanchors)
    sheet=bpy.data.images.new(key,width=count*128,height=1024,alpha=True)
    sheet.pixels.foreach_set(pixels.ravel())
    sheet.filepath_raw=str((scratch if args.preview else out)/(('preview_' if args.preview else '')+key+'.png'))
    sheet.file_format='PNG';sheet.save()
    manifest['clips'][key]={'file':key+'.png','frames':count,'duration':(end-start)/30,'loop':loop,'anchors':anchors,'source':filename+'.fbx'}
    print('CLIP_COMPLETE',key,flush=True)
if not args.preview:
    path=out/'manifest.json'
    if args.only and path.exists():
        previous=json.loads(path.read_text());previous['clips'].update(manifest['clips']);previous['directions']=manifest['directions'];manifest=previous
    path.write_text(json.dumps(manifest,indent=2))
print('RENDER_COMPLETE',flush=True)
