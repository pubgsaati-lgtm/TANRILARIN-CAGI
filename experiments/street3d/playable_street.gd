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
 prompt=Label.new()
 prompt.position=Vector2(20,65)
 prompt.add_theme_font_size_override("font_size",22)
 prompt.add_theme_color_override("font_outline_color",Color.BLACK)
 prompt.add_theme_constant_override("outline_size",5)
 help.get_parent().add_child(prompt)
 _update_sun()

func _update_sun() -> void:
 super._update_sun()
 help.text="WASD / OKLAR: yürü | E: eve gir | Q/Z: kamera | Tekerlek: yakınlaş | N: gece/gündüz | Esc: çık"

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
 var input=Vector2(
  float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
  float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
 var previous=actor.position
 move_player(input,minf(delta,0.1))
 var displacement=actor.position-previous
 if displacement.length()>0.001: facing_world=displacement.normalized()
 var view=cam.basis.inverse()*facing_world
 direction=ANIMATION.direction(Vector2(view.x,-view.y),direction)
 animation.step(delta,displacement.length()>0.001)
 refresh_actor()
 target=target.lerp(actor.position,1.0-exp(-8.0*delta))
 super._process(delta)
 var door=nearest_door()
 prompt.text=("E · "+("Baba yadigârı ev" if door==0 else "Ev "+str(door+1))+" · İçeri gir") if door>=0 else ""

func _input(event: InputEvent) -> void:
 if indoors: return
 if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_E:
  var door=nearest_door()
  if door>=0:
   enter_house(door)
   get_viewport().set_input_as_handled()
  return
 super._input(event)

func _unhandled_input(event: InputEvent) -> void:
 if not indoors: super._unhandled_input(event)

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
 game.v07_home.reparent(interior_layer)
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
