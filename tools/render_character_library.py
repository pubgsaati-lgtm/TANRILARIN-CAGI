"""Rebuild transparent eight-direction character sheets with Blender (no add-ons).
Usage: blender -b --factory-startup --python tools/render_character_library.py -- --actor elder
Sources and clip definitions: assets/characters/shared_library/catalog.json.
"""
import bpy, pathlib, math, json, sys, argparse
import numpy as np
from mathutils import Vector
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parent))
import pose_composition
import social_motion
from bpy_extras.object_utils import world_to_camera_view

p=argparse.ArgumentParser()
p.add_argument('--actor',default='elder')
p.add_argument('--preview',action='store_true')
p.add_argument('--only',default='')
p.add_argument('--catalog',default='')
p.add_argument('--out',default='')
args=p.parse_args(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [])
root=pathlib.Path(__file__).resolve().parents[1]
library=root/'assets/characters/shared_library'
catalog=json.loads((pathlib.Path(args.catalog) if args.catalog else library/'catalog.json').read_text(encoding='utf-8-sig'))
actor=catalog['actors'][args.actor]
out=pathlib.Path(args.out) if args.out else root/('assets/characters/'+args.actor+'_mixamo')
out.mkdir(parents=True,exist_ok=True)
scratch=root/('.test-runs/shared-render-'+args.actor)
scratch.mkdir(parents=True,exist_ok=True)
# Clip names describe the inspected pose, not just the original filename.
clips={key:(value['source'],value['frames'],value['loop']) for key,value in catalog['clips'].items()}
manifest={'cell':128,'directions':['down','left','right','up','down_right','down_left','up_right','up_left'],'clips':{}}
for key,(filename,count,loop) in clips.items():
    if args.only and key not in args.only.split(','): continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps=30
    bpy.ops.import_scene.gltf(filepath=str(library/actor['model']))
    sources=[o for o in bpy.data.objects if o.type=='MESH']
    source=sources[0]
    materials=list(source.data.materials)
    rigged=next((o for o in bpy.data.objects if o.type=='ARMATURE'),None)
    if actor.get('rig'):
        for o in sources:o.hide_render=True
        bpy.ops.import_scene.fbx(filepath=str(library/actor['rig']))
        arm=next(o for o in bpy.data.objects if o.type=='ARMATURE' and o!=rigged)
        mesh=next(o for o in bpy.data.objects if o.type=='MESH' and o not in sources)
    elif rigged:
        arm=rigged;mesh=source
    else: raise ValueError('Model has no skeleton. Supply a skinned Mixamo FBX rig.')
    arm.animation_data_create()
    spec=catalog['clips'][key]
    lower={}
    if spec.get('lower_pose'):
        base_key={'floor':'floor_idle','chair':'chair_idle','kneel':'idle','standing':'idle'}[spec['lower_pose']]
        before_base=set(bpy.data.objects)
        bpy.ops.import_scene.fbx(filepath=str(library/catalog['clips'][base_key]['source']))
        base_objects=[o for o in bpy.data.objects if o not in before_base]
        base_arm=next(o for o in base_objects if o.type=='ARMATURE')
        base_action=base_arm.animation_data.action
        arm.animation_data.action=base_action
        if hasattr(base_action,'slots') and len(base_action.slots): arm.animation_data.action_slot=base_action.slots[0]
        bpy.context.scene.frame_set(int(sum(base_action.frame_range)/2))
        lower=pose_composition.capture(arm,spec['lower_pose'])
        for obj in base_objects: obj.hide_render=True
    previous=set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=str(library/filename))
    imported=[o for o in bpy.data.objects if o not in previous]
    motion=next(o for o in imported if o.type=='ARMATURE')
    action=motion.animation_data.action
    if action is None: raise ValueError('FBX contains no animated action')
    # Match Mixamo namespace prefixes without guessing incompatible skeletons.
    target={b.name.split(':')[-1]:b.name for b in arm.pose.bones}
    from pose_composition import curves
    for fc in curves(action):
        import re
        m=re.search(r'pose.bones\["([^"]+)"\]',fc.data_path)
        if m:
            name=m.group(1).split(':')[-1]
            if name not in target:
                if any(part in name for part in ['Thumb','Index','Middle','Ring','Pinky','Toe','End']): continue
                raise ValueError('Incompatible bone: '+name)
            fc.data_path=fc.data_path.replace(m.group(1),target[name])

    if lower: pose_composition.strip_lower_channels(action,lower.keys())
    arm.animation_data.action=action
    if hasattr(action,'slots') and len(action.slots):arm.animation_data.action_slot=action.slots[0]
    authored_basis={}
    floor_upright=spec.get('upright_torso',False) and spec.get('lower_pose')=='floor'
    if spec.get('procedural') or floor_upright:
        bpy.context.scene.frame_set(int(sum(action.frame_range)/2))
        for bone in arm.pose.bones:
            if (spec.get('procedural') and (any(bone.name.endswith(side+part) for side in ['Left','Right'] for part in ['Arm','ForeArm','Hand']) or bone.name.endswith('Head'))) or (floor_upright and bone.name.endswith('Spine')):
                authored_basis[bone.name]=bone.matrix_basis.copy()
        pose_composition.strip_lower_channels(action,authored_basis.keys())
    for obj in imported:obj.hide_render=True
    mesh.data.materials.clear()
    for material in materials:
        mesh.data.materials.append(material)
        for node in material.node_tree.nodes:
            if node.type=='TEX_IMAGE' and node.image and node.image.name.startswith('Image_0'):material.node_tree.nodes.active=node
    start,end=social_motion.frame_range(spec,action.frame_range)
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
    scene.display.render_aa='8'
    scene.view_settings.view_transform='Standard'
    scene.view_settings.look='Medium High Contrast'
    scene.view_settings.exposure=0.6
    camera_data=bpy.data.cameras.new('SpriteCamera'); camera=bpy.data.objects.new('SpriteCamera',camera_data)
    scene.collection.objects.link(camera);scene.camera=camera
    camera_data.type='ORTHO';camera_data.ortho_scale=1.36
    count=1 if args.preview else max(count,min(spec.get('max_frames',48),math.ceil((end-start)/30*spec.get('sample_fps',10))))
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
            if lower: pose_composition.apply(arm,lower)
            for name,matrix in authored_basis.items(): arm.pose.bones[name].matrix_basis=matrix
            bpy.context.view_layer.update()
            if floor_upright: social_motion.upright(arm)
            social_motion.apply(arm,spec.get('procedural',''),(frame-start)/max(.001,end-start))
            hips=next(b for b in arm.pose.bones if b.name.endswith('Hips'))
            # Remove lateral root motion, preserve vertical movement and body proportions.
            arm.location=Vector((0,0,0));bpy.context.view_layer.update()
            hip=arm.matrix_world@hips.head
            arm.location.x=-hip.x;arm.location.y=-hip.y
            bpy.context.view_layer.update()
            projected=world_to_camera_view(scene,camera,arm.matrix_world@hips.head)
            ground=world_to_camera_view(scene,camera,Vector((0,0,0)))
            points={'hips':[round(projected.x*128,2),round((1-projected.y)*128,2)],'feet':[round(ground.x*128,2),round((1-ground.y)*128,2)]}
            for side in ['Left','Right']:
                hand=next(b for b in arm.pose.bones if b.name.endswith(side+'Hand'))
                uv=world_to_camera_view(scene,camera,arm.matrix_world@hand.head)
                points[side.lower()+'_hand']=[round(uv.x*128,2),round((1-uv.y)*128,2)]
            rowanchors.append(points)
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
    manifest['clips'][key]={'file':key+'.png','frames':count,'duration':spec.get('playback_duration',(end-start)/30),'loop':loop,'anchors':anchors,'source':filename}
    print('CLIP_COMPLETE',key,flush=True)
if not args.preview:
    path=out/'manifest.json'
    if args.only and path.exists():
        previous=json.loads(path.read_text());previous['clips'].update(manifest['clips']);previous['directions']=manifest['directions'];manifest=previous
    path.write_text(json.dumps(manifest,indent=2))
print('RENDER_COMPLETE',args.actor,flush=True)
