import bpy, pathlib, json, sys
# blender --background --factory-startup --disable-autoexec --python this.py -- source.blend
root=pathlib.Path(__file__).resolve().parents[3]
bpy.ops.wm.open_mainfile(filepath=sys.argv[sys.argv.index('--')+1])
obj=bpy.data.objects['jacaranda_tree_LOD1']
bpy.ops.object.select_all(action='DESELECT')
obj.hide_set(False);obj.hide_viewport=False;obj.hide_render=False;obj.select_set(True);bpy.context.view_layer.objects.active=obj
# Keep complete leaf cards. Generic decimation destroys their UV/alpha silhouettes.
import random
mesh=obj.data
leaf_index=next(i for i,m in enumerate(mesh.materials) if 'leaves' in m.name)
parent=list(range(len(mesh.vertices)))
def find(a):
 while parent[a]!=a:
  parent[a]=parent[parent[a]];a=parent[a]
 return a
for poly in mesh.polygons:
 if poly.material_index!=leaf_index: continue
 first=find(poly.vertices[0])
 for v in poly.vertices[1:]: parent[find(v)]=first
components={}
for poly in mesh.polygons:
 if poly.material_index==leaf_index:
  key=find(poly.vertices[0]);components.setdefault(key,[]).append(poly.index)
print('LEAF_COMPONENTS',len(components),'largest',max(map(len,components.values())),flush=True)
rng=random.Random(841)
leaf_faces=[]
for faces in components.values():
 if rng.random()<.15: leaf_faces.extend(faces)
# Preserve all UVs on complete retained cards and simplify only the wood.
def subset(name,indices):
 used={v for idx in indices for v in mesh.polygons[idx].vertices}
 mapping={v:i for i,v in enumerate(sorted(used))}
 new=bpy.data.meshes.new(name)
 new.from_pydata([mesh.vertices[v].co for v in sorted(used)],[],[[mapping[v] for v in mesh.polygons[idx].vertices] for idx in indices])
 for mat in mesh.materials:new.materials.append(mat)
 uv=new.uv_layers.new()
 old_uv=mesh.uv_layers.active
 for polygon,idx in zip(new.polygons,indices):
  polygon.material_index=mesh.polygons[idx].material_index;polygon.use_smooth=True
  for loop,oldloop in zip(polygon.loop_indices,mesh.polygons[idx].loop_indices):uv.data[loop].uv=old_uv.data[oldloop].uv
 result=bpy.data.objects.new(name,new);bpy.context.scene.collection.objects.link(result)
 result.matrix_world=obj.matrix_world.copy()
 return result
leaves=subset('Village_leaf_cards',leaf_faces)
wood=subset('Village_branches',[p.index for p in mesh.polygons if p.material_index!=leaf_index])
obj.hide_render=True;obj.hide_set(True)
obj=wood
bpy.context.view_layer.objects.active=obj
mod=obj.modifiers.new('Village branch budget','DECIMATE');mod.ratio=.30
bpy.ops.object.modifier_apply(modifier=mod.name)
for image in bpy.data.images:
 if image.size[0]>1024:
  image.scale(1024,1024);image.pack()
for m in obj.data.materials:
 m.use_backface_culling=False
# Normalize the source once; runtime uses one uniform scale.
from mathutils import Vector
trunk=bpy.data.objects['jacaranda_tree_trunk_LOD1']
bounds=[o.matrix_world@Vector(v) for o in [obj,leaves,trunk] for v in o.bound_box]
lo=Vector(tuple(min(v[i] for v in bounds) for i in range(3)));hi=Vector(tuple(max(v[i] for v in bounds) for i in range(3)))
center=Vector(((lo.x+hi.x)/2,(lo.y+hi.y)/2,lo.z))
for v in obj.data.vertices: v.co=(obj.matrix_world@v.co-center)*(6.5/(hi.z-lo.z))
obj.matrix_world.identity()
for v in leaves.data.vertices: v.co=(leaves.matrix_world@v.co-center)*(6.5/(hi.z-lo.z))
leaves.matrix_world.identity()
trunk=bpy.data.objects['jacaranda_tree_trunk_LOD1']
bpy.context.scene.collection.objects.link(trunk)
trunk.hide_set(False);trunk.hide_viewport=False;trunk.hide_render=False
bpy.context.view_layer.objects.active=trunk
mod=trunk.modifiers.new('Trunk budget','DECIMATE');mod.ratio=.35
bpy.ops.object.modifier_apply(modifier=mod.name)
for v in trunk.data.vertices: v.co=(trunk.matrix_world@v.co-center)*(6.5/(hi.z-lo.z))
trunk.matrix_world.identity()
bpy.ops.object.select_all(action='DESELECT');obj.select_set(True);trunk.select_set(True);leaves.select_set(True)

out=root/'experiments/street3d/assets/trees';out.mkdir(parents=True,exist_ok=True)
bpy.ops.export_scene.gltf(filepath=str(out/'jacaranda_village.glb'),export_format='GLB',use_selection=True,export_yup=True,export_image_format='AUTO',export_materials='EXPORT',export_cameras=False,export_lights=False)
obj.data.calc_loop_triangles()
print('EXPORTED_TREE',len(obj.data.loop_triangles),list(obj.dimensions))
