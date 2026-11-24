extends SceneTree
var errors: Array[String]=[]
var triangles=0
var surfaces=0
var foliage=false
var materials={}
func check(ok: bool,message: String) -> void:
 if not ok: errors.append(message)
func inspect(node: Node) -> void:
 if node is MeshInstance3D:
  for i in range(node.mesh.get_surface_count()):
   surfaces+=1
   var arrays=node.mesh.surface_get_arrays(i)
   triangles+=arrays[Mesh.ARRAY_INDEX].size()/3
   var material=node.mesh.surface_get_material(i)
   check(material is StandardMaterial3D,"Missing PBR tree material")
   if material is StandardMaterial3D:
    materials[material.resource_name]=true
    check(material.albedo_texture!=null,"Missing embedded tree albedo")
    if material.albedo_texture!=null: check(material.albedo_texture.get_width()<=1024,"Oversized tree texture")
    if "leaves" in material.resource_name.to_lower():
     foliage=true
     check(material.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR,"Foliage is not alpha masked")
     check(material.cull_mode==BaseMaterial3D.CULL_DISABLED,"Leaves disappear from behind")
 for child in node.get_children(): inspect(child)
func _initialize():
 var document=GLTFDocument.new()
 var state=GLTFState.new()
 check(document.append_from_file("res://experiments/street3d/assets/trees/jacaranda_village.glb",state)==OK,"Tree GLB failed to load")
 var tree=document.generate_scene(state)
 if tree!=null:
  inspect(tree)
  tree.free()
 check(materials.keys().any(func(n): return "trunk" in n) and materials.keys().any(func(n): return "branches" in n),"Separate trunk or branches missing")
 check(foliage,"Leaf material missing")
 check(triangles>0 and triangles<400000,"Tree exceeded triangle budget")
 print("TREE ASSET: ",surfaces," surfaces / ",triangles," triangles / failures=",errors)
 quit(0 if errors.is_empty() else 1)
