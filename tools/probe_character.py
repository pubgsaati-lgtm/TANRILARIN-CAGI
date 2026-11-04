"""Inspect imported FBX/GLB without executing embedded scripts; used by Toolkit jobs."""
import bpy,sys,json,pathlib
args=sys.argv[sys.argv.index('--')+1:]
source,out=args
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps=30
if source.lower().endswith('.fbx'):bpy.ops.import_scene.fbx(filepath=source)
else:bpy.ops.import_scene.gltf(filepath=source)
arms=[o for o in bpy.data.objects if o.type=='ARMATURE']
meshes=[o for o in bpy.data.objects if o.type=='MESH']
actions=[a for a in bpy.data.actions if a.frame_range[1]>a.frame_range[0]]
bones=[b.name.split(':')[-1] for b in arms[0].data.bones] if arms else []
result={'bones':bones,'meshes':len(meshes),'rigged':bool(arms and meshes),
        'actions':[{'name':a.name,'start':float(a.frame_range[0]),'end':float(a.frame_range[1]),'duration':float(a.frame_range[1]-a.frame_range[0])/30} for a in actions]}
pathlib.Path(out).write_text(json.dumps(result),encoding='utf-8')
print('PROBE_COMPLETE',flush=True)
