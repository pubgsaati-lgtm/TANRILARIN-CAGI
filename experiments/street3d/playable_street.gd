extends "street_preview.gd"

const ANIMATION = preload("res://scripts/visual/FounderAnimation.gd")
const PAGES = preload("res://scripts/visual/AnimationPages.gd")
var actor: Sprite3D
var animation = ANIMATION.new()
var direction := 0
var indoors := false
var game
var interior_layer: CanvasLayer
var active_door := -1
var room_ids := ["karakuyu.founder_home","street_preview.house_2","street_preview.house_3"]
var prompt: Label
var facing_world := Vector3(0,0,1)
var navigation: AStarGrid2D
var mouse_route := PackedVector2Array()
var clicked_door := -1
var destination_marker: MeshInstance3D

func _ready() -> void:
 super._ready()
 camera_controls_enabled=false
 zoom_i=1
 actor=Sprite3D.new()
 actor.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 actor.pixel_size=0.028
 actor.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
 actor.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
 actor.shaded=true
 actor.position=Vector3(-2,0,7)
 world.add_child(actor)
 actor.position.y=height(actor.position.x,actor.position.z)+0.05
 animation.reset()
 refresh_actor()
 target=actor.position
 _update_cam(true)
 build_navigation()
 destination_marker=MeshInstance3D.new()
 var ring=TorusMesh.new()
 ring.inner_radius=.16
 ring.outer_radius=.22
 destination_marker.mesh=ring
 var marker_material=StandardMaterial3D.new()
 marker_material.albedo_color=Color(.82,.66,.29)
 marker_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 destination_marker.material_override=marker_material
 destination_marker.hide()
 world.add_child(destination_marker)
 prompt=Label.new()
 prompt.position=Vector2(20,65)
 prompt.add_theme_font_size_override("font_size",22)
 prompt.add_theme_color_override("font_outline_color",Color.BLACK)
 prompt.add_theme_constant_override("outline_size",5)
 help.get_parent().add_child(prompt)
 _update_sun()

func _update_sun() -> void:
 super._update_sun()
 help.text="SOL TIK: yürü / kapıya git | E: eve gir | Q/Z: kamera | Tekerlek: yakınlaş | N: gece/gündüz"

func can_walk(point: Vector3) -> bool:
 if abs(point.x)>27 or point.z< -10 or point.z>18: return false
 for i in range(houses.size()):
  var c: Vector2=houses[i].c
  var half_width: float=3.5 if i<2 else 4.0
  if abs(point.x-c.x)<half_width+0.35 and abs(point.z-c.y)<2.85: return false
 return true

func move_player(input: Vector2, delta: float) -> void:
 if indoors or input.length_squared()==0: return
 var right=Vector3(cam.basis.x.x,0,cam.basis.x.z).normalized()
 var backward=Vector3(cam.basis.z.x,0,cam.basis.z.z).normalized()
 var movement=(right*input.normalized().x+backward*input.normalized().y)*4.5*delta
 # Small steps prevent tunnelling through houses during a long frame.
 var steps=maxi(1,ceili(movement.length()/0.15))
 for step in range(steps):
  var next=actor.position+Vector3(movement.x/steps,0,0)
  if can_walk(next): actor.position=next
  next=actor.position+Vector3(0,0,movement.z/steps)
  if can_walk(next): actor.position=next
 actor.position.y=height(actor.position.x,actor.position.z)+0.05

func refresh_actor() -> void:
 var info: Dictionary=ANIMATION.clip_info(animation.clip)
 if info.is_empty(): return
 var frame: int=animation.frame_index()
 actor.texture=ANIMATION.texture(animation.clip,frame)
 actor.hframes=PAGES.columns(info,frame)
 actor.vframes=8
 actor.frame=direction*actor.hframes+PAGES.local_frame(info,frame)
 var foot: Vector2=animation.anchor(direction)
 actor.offset=Vector2(64-foot.x,foot.y-64)

func door_position(index: int) -> Vector3:
 var c: Vector2=houses[index].c
 var width: float=7.0 if index<2 else 8.0
 var point=Vector3(c.x-width*0.2,0,c.y+4.2)
 point.y=height(point.x,point.z)+0.05
 return point

func nearest_door() -> int:
 var nearest := -1
 var distance := 2.0
 for i in range(houses.size()):
  var d=Vector2(actor.position.x,actor.position.z).distance_to(Vector2(door_position(i).x,door_position(i).z))
  if d<distance:
   distance=d
   nearest=i
 return nearest

func _process(delta: float) -> void:
 if actor==null or indoors: return
 var previous=actor.position
 advance_mouse_route(minf(delta,.1))
 var displacement=actor.position-previous
 if displacement.length()>0.001: facing_world=displacement.normalized()
 var view=cam.basis.inverse()*facing_world
 direction=ANIMATION.direction(Vector2(view.x,-view.y),direction)
 animation.step(delta,displacement.length()>0.001)
 refresh_actor()
 track_player_camera(delta)
 super._process(delta)
 var door=nearest_door()
 prompt.text=("E · "+("Baba yadigârı ev" if door==0 else "Ev "+str(door+1))+" · İçeri gir") if door>=0 else ""

func _input(event: InputEvent) -> void:
 if indoors: return
 if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
  var hovered=get_viewport().gui_get_hovered_control()
  if hovered!=null and hovered.mouse_filter!=Control.MOUSE_FILTER_IGNORE: return
  var origin=cam.project_ray_origin(event.position)
  var ray=cam.project_ray_normal(event.position)
  var point=origin+ray*((0.0-origin.y)/ray.y)
  for i in range(3):
   point=origin+ray*((height(point.x,point.z)-origin.y)/ray.y)
  clicked_door=-1
  for i in range(houses.size()):
   if Vector2(point.x,point.z).distance_to(Vector2(door_position(i).x,door_position(i).z))<1.5:
    point=door_position(i)
    clicked_door=i
    break
  set_mouse_destination(Vector2(point.x,point.z))
  get_viewport().set_input_as_handled()
  return
 if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_E:
  var door=nearest_door()
  if door>=0:
   enter_house(door)
   get_viewport().set_input_as_handled()
  return
 super._input(event)

func _unhandled_input(event: InputEvent) -> void:
 if indoors: return
 if event is InputEventMouseButton and event.pressed:
  if event.button_index==MOUSE_BUTTON_WHEEL_UP: zoom_i=0
  elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN: zoom_i=1

func setup_interiors() -> void:
 if game!=null: return
 game=preload("preview_game.gd").new()
 add_child(game)
 game.process_mode=Node.PROCESS_MODE_DISABLED
 game.hide()
 game.ui.hide()
 interior_layer=CanvasLayer.new()
 interior_layer.layer=20
 add_child(interior_layer)
 var original_home=game.v07_home
 game.v07_home=preload("preview_home.gd").new()
 game.v07_home.life=game.life
 interior_layer.add_child(game.v07_home)
 game.v07_home.home_action.connect(game._v07_home_action)
 original_home.queue_free()
 game.v07_home.home_action.connect(on_home_action)
 if game.life.interiors.rooms.has(room_ids[0]):
  var authored: Dictionary=game.life.state.data.properties[room_ids[0]]
  authored["layout"]=[]
  authored["floor_layouts"]={"0":[],"1":[]}
  authored.erase("studio_signature")
  authored.erase("studio_signature_floor_1")
 # Additional houses get independent properties, never aliases of the founder home.
 for i in [1,2]:
  var property: Dictionary=game.life.state.data.properties["karakuyu.founder_home"].duplicate(true)
  property["name"]="Sokak evi "+str(i+1)
  property["owners"]=[-1]
  property.erase("floorplan")
  property.erase("studio_signature")
  preload("res://scripts/life/FloorplanRooms.gd").install(property,"anatolian_"+str(i+1))
  game.life.state.data.properties[room_ids[i]]=property

func enter_house(index: int) -> void:
 if indoors or index<0 or index>=houses.size(): return
 setup_interiors()
 active_door=index
 mouse_route.clear()
 destination_marker.hide()
 indoors=true
 game.life.home_id=room_ids[index]
 var property: Dictionary=game.life.state.data.properties[room_ids[index]]
 property["active_floor"]=0
 game.home_items=property.get("layout",[]).duplicate(true)
 game.home_layout_started=true
 game.inside_home=true
 game.minute=int(hour*60)
 game.v07_home.configure(game.home_items,false)
 game.v07_home.set_fire_lit(bool(property.get("fire_lit",false)))
 game.v07_home.show()
 svc.hide()
 help.get_parent().hide()
 sub.render_target_update_mode=SubViewport.UPDATE_DISABLED

func on_home_action(action_name: String, _payload: Dictionary) -> void:
 if action_name!="exit" or game.inside_home: return
 indoors=false
 actor.position=door_position(active_door)
 target=actor.position
 _update_cam(true)
 svc.show()
 help.get_parent().show()
 sub.render_target_update_mode=SubViewport.UPDATE_ALWAYS


func _update_cam(instant: bool=false) -> void:
 var wanted=18.0 if zoom_i==0 else 22.0
 cam.size=wanted if instant else lerpf(cam.size,wanted,.18)
 var basis=Basis.from_euler(Vector3(deg_to_rad(-30.),deg_to_rad(orbit),0))
 cam.transform=Transform3D(basis,target+basis.z*120.)

func build_navigation() -> void:
 navigation=AStarGrid2D.new()
 navigation.region=Rect2i(-134,-134,269,269)
 navigation.cell_size=Vector2(.5,.5)
 navigation.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 navigation.update()
 for y in range(-134,135):
  for x in range(-134,135):
   navigation.set_point_solid(Vector2i(x,y),not can_walk(Vector3(x*.5,0,y*.5)))

func nearest_walk_cell(point: Vector2) -> Vector2i:
 var cell=Vector2i(roundi(point.x*2),roundi(point.y*2))
 for radius in range(6):
  for y in range(-radius,radius+1):
   for x in range(-radius,radius+1):
    var candidate=cell+Vector2i(x,y)
    if navigation.is_in_boundsv(candidate) and not navigation.is_point_solid(candidate): return candidate
 return Vector2i(9999,9999)

func set_mouse_destination(point: Vector2) -> void:
 var from=nearest_walk_cell(Vector2(actor.position.x,actor.position.z))
 var to=nearest_walk_cell(point)
 mouse_route.clear()
 if not navigation.is_in_boundsv(from) or not navigation.is_in_boundsv(to): return
 mouse_route=navigation.get_point_path(from,to)
 if mouse_route.is_empty():
  destination_marker.hide()
  return
 var last=mouse_route[mouse_route.size()-1]
 destination_marker.position=Vector3(last.x,height(last.x,last.y)+.06,last.y)
 destination_marker.show()

func advance_mouse_route(delta: float) -> void:
 while not mouse_route.is_empty() and Vector2(actor.position.x,actor.position.z).distance_to(mouse_route[0])<.12:
  mouse_route.remove_at(0)
 if mouse_route.is_empty():
  destination_marker.hide()
  if clicked_door>=0 and nearest_door()==clicked_door:
   var door=clicked_door
   clicked_door=-1
   enter_house.call_deferred(door)
  return
 var offset=mouse_route[0]-Vector2(actor.position.x,actor.position.z)
 var world_dir=Vector3(offset.x,0,offset.y).normalized()
 var right=Vector3(cam.basis.x.x,0,cam.basis.x.z).normalized()
 var backward=Vector3(cam.basis.z.x,0,cam.basis.z.z).normalized()
 move_player(Vector2(world_dir.dot(right),world_dir.dot(backward)),minf(delta,offset.length()/4.5))

func track_player_camera(delta: float) -> void:
 target=target.lerp(actor.position,1.0-exp(-8.0*delta))
