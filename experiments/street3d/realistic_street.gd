extends "playable_street.gd"
const PACK="res://experiments/street3d/assets/theotown/"
var building_catalog: Array=[]
var terrain_material: ShaderMaterial
var leaf_material: ShaderMaterial
var tree_points: Array[Vector2]=[]
var imported_models := 0
var weather_controller
var building_materials: Array=[]

func _plan_houses() -> void:
 building_catalog=JSON.parse_string(FileAccess.get_file_as_string("res://experiments/street3d/assets/trellis/catalog.json"))
 var locations=[Vector2(-20,-4),Vector2(0,-4),Vector2(20,-4),Vector2(-44,-4),Vector2(44,-4),
  Vector2(-44,-48),Vector2(-22,-48),Vector2(0,-48),Vector2(22,-48),Vector2(44,-48),
  Vector2(-50,54),Vector2(-30,54),Vector2(-10,54),Vector2(10,54),Vector2(30,54),Vector2(50,54)]
 houses=[]
 room_ids=[]
 for i in range(building_catalog.size()):
  houses.append({"c":locations[i],"tan":Vector2.RIGHT,"church":false})
  room_ids.append("karakuyu.founder_home" if i==0 else "street_preview.house_"+str(i+1))

func _setup_materials() -> void:
 super._setup_materials()
 terrain_material=ShaderMaterial.new()
 terrain_material.shader=preload("terrain_detail.gdshader")
 for pair in [["grass_tex","c_grass.png"],["dirt_tex","c_dirt.png"],["soil_tex","c_plowed.png"]]:
  var path=PACK+"terrain/"+pair[1]
  var img: Image=load(path).get_image() if ResourceLoader.exists(path) else Image.load_from_file(path)
  img.generate_mipmaps()
  terrain_material.set_shader_parameter(pair[0],ImageTexture.create_from_image(img))
 leaf_material=ShaderMaterial.new()
 leaf_material.shader=preload("foliage.gdshader")

func _build_terrain() -> void:
 super._build_terrain()
 var mesh=world.get_child(world.get_child_count()-1)
 mesh.material_override=terrain_material

func road_dist(p: Vector2) -> float:
 var best=super.road_dist(p)
 for i in range(houses.size()):
  var c: Vector2=houses[i].c
  var front=c+Vector2(float(building_catalog[i].door[0]),float(building_catalog[i].door[1]))
  best=minf(best,dist_to_polyline(p,[front,Vector2(front.x,c.y+10)]))
 for z in [6.,-38.,64.]:
  best=minf(best,dist_to_polyline(p,[Vector2(-52,z),Vector2(52,z)]))
 return best

func load_model(path: String) -> Node3D:
 var doc=GLTFDocument.new()
 var state=GLTFState.new()
 var error: int
 if FileAccess.file_exists(path+".raw"):
  error=doc.append_from_buffer(FileAccess.get_file_as_bytes(path+".raw"),path.get_base_dir(),state)
 else:
  error=doc.append_from_file(path,state)
 if error!=OK:
  push_error("Model yÃ¼klenemedi: "+path)
  return Node3D.new()
 imported_models+=1
 return doc.generate_scene(state)

func _build_houses() -> void:
 for i in range(building_catalog.size()):
  var entry: Dictionary=building_catalog[i]
  var c: Vector2=houses[i].c
  var model=load_model("res://experiments/street3d/assets/trellis/"+entry.file)
  var bounds=model_bounds(model,Transform3D.IDENTITY)
  var factor=float(entry.width)/maxf(bounds.size.x,.001)
  var center=bounds.position+bounds.size*.5
  var holder=Node3D.new()
  holder.add_child(model)
  holder.scale=Vector3.ONE*factor
  model.position-=Vector3(center.x,bounds.position.y,center.z)
  entry.depth=bounds.size.z*factor
  entry.door=[0,float(entry.depth)*.5+1.15]
  collect_materials(model)
  model=holder
  model.name=entry.id
  model.position=Vector3(c.x,height(c.x,c.y),c.y)
  world.add_child(model)
  var light=OmniLight3D.new()
  var door=door_position(i)
  light.position=door+Vector3(0,2.1,-.5)
  light.light_color=Color(1,.64,.34)
  light.omni_range=5.0
  light.shadow_enabled=i<3
  world.add_child(light)
  lanterns.append(light)

func _leaf_mesh() -> ArrayMesh:
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for coords in [[Vector3(-.5,0,0),Vector2(0,0)],[Vector3(.5,0,0),Vector2(1,0)],[Vector3(.5,1,0),Vector2(1,1)],
  [Vector3(-.5,0,0),Vector2(0,0)],[Vector3(.5,1,0),Vector2(1,1)],[Vector3(-.5,1,0),Vector2(0,1)]]:
  st.set_normal(Vector3.FORWARD)
  st.set_uv(coords[1])
  st.set_color(Color.WHITE)
  st.add_vertex(coords[0])
 var mesh=st.commit()
 mesh.surface_set_material(0,leaf_material)
 return mesh

func _build_trees() -> void:
 var trunk=CylinderMesh.new()
 trunk.top_radius=.07
 trunk.bottom_radius=.18
 trunk.height=1
 trunk.radial_segments=9
 trunk.material=base_mat
 var trunks: Array=[]
 var leaves: Array=[]
 for pt in tree_candidates():
  if _blocked(pt) or (forest_noise.get_noise_2dv(pt)<.12 and rng.randf()>.12): continue
  var close=false
  for other in tree_points:
   if pt.distance_to(other)<3.5:
    close=true
    break
  if close: continue
  tree_points.append(pt)
  var h=rng.randf_range(4.0,6.8)
  var base=Vector3(pt.x,height(pt.x,pt.y),pt.y)
  trunks.append([Transform3D(Basis().scaled(Vector3(1,h,1)),base+Vector3(0,h*.5,0)),Color(.23,.17,.105)])
  for branch in range(7):
   var angle=branch*TAU/7+rng.randf()*.4
   var dir=Vector3(cos(angle),.7,sin(angle)).normalized()
   var length=rng.randf_range(1.4,2.8)
   var origin=base+Vector3(0,h*.55+branch*.18,0)
   trunks.append([Transform3D(Basis(Quaternion(Vector3.UP,dir)).scaled(Vector3(.5,length,.5)),origin+dir*length*.5),Color(.25,.19,.12)])
  for k in range(95):
   var offset=Vector3(rng.randf_range(-1,1),rng.randf_range(-.7,.9),rng.randf_range(-1,1))
   if offset.length()>1.1: continue
   offset*=h*.47
   var size=rng.randf_range(.9,1.65)
   var basis=Basis.from_euler(Vector3(rng.randf_range(-1,1),rng.randf()*TAU,rng.randf_range(-.6,.6))).scaled(Vector3.ONE*size)
   var green=Color(.18,.28,.075).lerp(Color(.31,.39,.14),rng.randf())
   leaves.append([Transform3D(basis,base+Vector3(0,h*.8,0)+offset),green])
 _multimesh(trunk,trunks)
 _multimesh(_leaf_mesh(),leaves)

func _build_fields() -> void:
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 # Narrow stems and individual wheat ears replace rectangular blocks.
 box(st,Vector3(0,.38,0),Vector3(.018,.76,.018),Color.WHITE)
 for i in range(4):
  for side in [-1.,1.]:
   box(st,Vector3(side*.022,.64+i*.038,0),Vector3(.028,.065,.025),Color(.88,.8,.6))
 var crop=st.commit()
 crop.surface_set_material(0,base_mat)
 var plants: Array=[]
 for f in FIELDS:
  var poly: Array=f.poly
  var rect=Rect2(poly[0],Vector2.ZERO)
  for pt in poly: rect=rect.expand(pt)
  var x=rect.position.x
  while x<rect.end.x:
   var z=rect.position.y
   while z<rect.end.y:
    var point=Vector2(x+rng.randf_range(-.07,.07),z+rng.randf_range(-.08,.08))
    var clear=Geometry2D.is_point_in_polygon(point,PackedVector2Array(poly)) and road_dist(point)>2.2
    for house in houses:
     if point.distance_to(house.c)<7: clear=false
    if clear and f.state!="plowed":
     var tall=rng.randf_range(.8,1.3) if f.state=="ripe" else .6
     if f.state=="stubble": tall=.18
     var color=Color(.56,.43,.19) if f.state=="ripe" else Color(.28,.37,.12)
     plants.append([Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(1,tall,1)),Vector3(point.x,height(point.x,point.y),point.y)),color])
    z+=.29
   x+=.34
 _multimesh(crop,plants)

func _build_props() -> void:
 var source: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(PACK+"source_manifest.json"))
 var placements=[
  ["source_ae4719b1.glb",Vector3(7,0,-26),Vector3(4,2,13)],
  ["source_b43a0b73.glb",Vector3(-54,0,-18),Vector3(7,12,7)],
  ["source_1e239a4c.glb",Vector3(-49,0,-18),Vector3(10,5,2)],
  ["source_6ca28730.glb",Vector3(52,0,-17),Vector3(6,10,6)]]
 for placement in placements:
  for item in source.models:
   if str(item.file)!=str(placement[0]): continue
   var model=load_model(PACK+"models/"+item.file)
   world.add_child(model)
   var bounds=model_bounds(model,Transform3D.IDENTITY)
   var wanted: Vector3=placement[2]
   var scale_factor=wanted.y/maxf(bounds.size.y,.001)
   model.scale=Vector3.ONE*scale_factor
   var center=bounds.position+bounds.size*.5
   var loc: Vector3=placement[1]
   model.position=loc-Vector3(center.x,bounds.position.y,center.z)*scale_factor
   model.position.y+=height(loc.x,loc.z)
   if placement==placements[0]:
    model.scale=Vector3(wanted.x/maxf(bounds.size.x,.001),wanted.y/maxf(bounds.size.y,.001),wanted.z/maxf(bounds.size.z,.001))
    model.position=loc-Vector3(center.x,bounds.position.y,center.z)*model.scale
    model.position.y=.1-bounds.position.y*model.scale.y
   break

func model_bounds(node: Node3D, parent: Transform3D) -> AABB:
 var transform=parent*node.transform
 var result=AABB()
 if node is MeshInstance3D: result=transform*node.get_aabb()
 for child in node.get_children():
  if child is Node3D:
   var child_box=model_bounds(child,transform)
   if child_box.size.length()>0: result=child_box if result.size.length()==0 else result.merge(child_box)
 return result

func door_position(index: int) -> Vector3:
 var c: Vector2=houses[index].c
 var door: Array=building_catalog[index].door
 var point=Vector3(c.x+float(door[0]),0,c.y+float(door[1]))
 point.y=height(point.x,point.z)+.05
 return point

func can_walk(point: Vector3) -> bool:
 if absf(point.x)>66 or absf(point.z)>67: return false
 var pt=Vector2(point.x,point.z)
 if dist_to_polyline(pt,RIVER)<4.2 and absf(point.x-7)>1.6: return false
 for i in range(houses.size()):
  var c: Vector2=houses[i].c
  var w=float(building_catalog[i].width)*.5+.28
  var d=float(building_catalog[i].depth)*.5+.28
  if absf(point.x-c.x)<w and absf(point.z-c.y)<d: return false
 for trunk in tree_points:
  if pt.distance_to(trunk)<.32: return false
 return true

func setup_interiors() -> void:
 if game!=null: return
 super.setup_interiors()
 for i in range(3,room_ids.size()):
  var property: Dictionary=game.life.state.data.properties[room_ids[1]].duplicate(true)
  property["name"]=str(building_catalog[i].id).replace("_"," ").capitalize()
  property["active_floor"]=0
  game.life.state.data.properties[room_ids[i]]=property

func _process(delta: float) -> void:
 super._process(delta)
 if terrain_material!=null:
  terrain_material.set_shader_parameter("snow",snow)
  terrain_material.set_shader_parameter("wet",wet)
 if actor!=null and not indoors and absf(actor.position.x-7)<1.6 and dist_to_polyline(Vector2(actor.position.x,actor.position.z),RIVER)<5:
  actor.position.y=.5

func _update_sun() -> void:
 super._update_sun()
 if env!=null:
  env.ssao_intensity=1.4
  env.ambient_light_energy*=.8
  sun.light_angular_distance=.6


func _build_water() -> void:
 super._build_water()
 var water=world.get_child(world.get_child_count()-1)
 var material=ShaderMaterial.new()
 material.shader=preload("water.gdshader")
 water.material_override=material


func _ready() -> void:
 super._ready()
 actor.position=door_position(0)+Vector3(0,0,3)
 target=actor.position
 _update_cam(true)
 weather_controller=preload("weather.gd").new()
 weather_controller.street=self
 add_child(weather_controller)

func collect_materials(node: Node) -> void:
 if node is MeshInstance3D:
  for i in range(node.mesh.get_surface_count()):
   var material=node.get_active_material(i)
   if material is StandardMaterial3D:
    material.roughness=maxf(.72,material.roughness)
    material.metallic=0
    building_materials.append(material)
 for child in node.get_children(): collect_materials(child)

func tree_candidates() -> Array[Vector2]:
 var points: Array[Vector2]=[]
 for n in range(1800): points.append(Vector2(rng.randf_range(-67,67),rng.randf_range(-67,67)))
 return points
