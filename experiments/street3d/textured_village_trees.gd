extends RefCounted
# Shared meshes/materials, spatially batched to keep off-screen trees culled.
const MODEL="res://experiments/street3d/assets/trees/jacaranda_village.glb"
static func collect(node: Node3D,parent: Transform3D,parts: Array) -> void:
 var transform=parent*node.transform
 if node is MeshInstance3D:
  for surface in range(node.mesh.get_surface_count()):
   var material=node.mesh.surface_get_material(surface)
   if material is BaseMaterial3D:
    material.cull_mode=BaseMaterial3D.CULL_DISABLED
    material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    material.roughness=maxf(material.roughness,.85)
    if "leaves" in material.resource_name.to_lower():
     material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
     material.alpha_scissor_threshold=.4
  parts.append([node.mesh,transform])
 for child in node.get_children():
  if child is Node3D: collect(child,transform,parts)
static func build(street) -> void:
 var prototype: Node3D=street.load_model(MODEL)
 var parts: Array=[]
 collect(prototype,Transform3D.IDENTITY,parts)
 if parts.is_empty():
  prototype.free()
  push_error("Village tree model contains no mesh")
  return
 var buckets: Dictionary={}
 for point in street.tree_candidates():
  if street._blocked(point): continue
  var near=false
  for existing in street.tree_points:
   if point.distance_to(existing)<6.0: near=true; break
  if near: continue
  street.tree_points.append(point)
  var size=street.rng.randf_range(.78,1.08)
  var basis=Basis(Vector3.UP,street.rng.randf()*TAU)*Basis.from_scale(Vector3.ONE*size)
  var transform=Transform3D(basis,Vector3(point.x,street.height(point.x,point.y),point.y))
  var cell=Vector2i(floori(point.x/18.0),floori(point.y/18.0))
  if not buckets.has(cell): buckets[cell]=[]
  buckets[cell].append(transform)
 var container=Node3D.new()
 container.name="TexturedVillageTrees"
 street.world.add_child(container)
 for cell in buckets:
  for part in parts:
   var batch=MultiMesh.new()
   batch.transform_format=MultiMesh.TRANSFORM_3D
   batch.mesh=part[0]
   batch.instance_count=buckets[cell].size()
   for i in range(batch.instance_count): batch.set_instance_transform(i,buckets[cell][i]*part[1])
   var instance=MultiMeshInstance3D.new()
   instance.multimesh=batch
   container.add_child(instance)
 prototype.free()
