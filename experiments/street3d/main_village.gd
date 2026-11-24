extends "realistic_street.gd"
const MAP=preload("village_map.gd")
const BUILDING_GEOMETRY=preload("building_geometry.gd")
# Atlas padding is not physical height: HQ bodies occupy ~88px in 128px
# cells, while the legacy normalized bodies occupy 52px in 64px cells.
const ADULT_HEIGHT=1.45
const WALK_SPEED=1.35
const HQ_PIXEL_SIZE=ADULT_HEIGHT/88.0
const LEGACY_PIXEL_SIZE=ADULT_HEIGHT/52.0
const SHARED=preload("res://scripts/visual/SharedCharacterAnimation.gd")
var map_buildings: Array=[]
var map_roads: Array=[]
var footprints: Array[Rect2]=[]
var building_solids: Array[Dictionary]=[]
var grass_material: ShaderMaterial
var npc_views: Array=[]
var model_cache: Dictionary={}
var bounds_cache: Dictionary={}
var ready_village:=false
var routine_timer:=0.0
var previous_weather:=-1
var status: Label
var notice: Label
var notice_left:=0.0
var region:="karakuyu"
var clicked_npc=-1
var camera_follow_held:=false
var camera_dragging:=false
var observed_world
var weather_override:=false
var automatic_weather: Button

func to_world(point: Vector2) -> Vector3:
 var p=MAP.ground(point)
 return Vector3(p.x,height(p.x,p.y)+.05,p.y)
func to_map(point: Vector3) -> Vector2: return MAP.map_point(Vector2(point.x,point.z))

func _ready() -> void:
 setup_interiors()
 observed_world=game.world
 region=game.life_state.data.region_id
 map_buildings=MAP.buildings(game)
 map_roads=MAP.roads(region)
 super._ready()
 actor.pixel_size=HQ_PIXEL_SIZE
 actor.position=safe_world(game.player.position)
 target=actor.position
 _update_cam(true)
 install_npc_navigation()
 build_npc_views()
 game.bridge=self
 game.world.process_mode=Node.PROCESS_MODE_DISABLED
 for npc in game.villagers: npc.process_mode=Node.PROCESS_MODE_ALWAYS
 game.player.process_mode=Node.PROCESS_MODE_DISABLED
 disable_cameras(game)
 game.world.hide()
 game.ui.show()
 game.weather_overlay.hide()
 game.process_mode=Node.PROCESS_MODE_INHERIT
 game.life.process_mode=Node.PROCESS_MODE_INHERIT
 hour=game.minute/60.0
 weather_controller.weather_selected.connect(func(_index): weather_override=true)
 automatic_weather=Button.new()
 automatic_weather.text="Mevsime göre"
 automatic_weather.focus_mode=Control.FOCUS_NONE
 automatic_weather.pressed.connect(use_natural_weather)
 weather_controller.panel.add_child(automatic_weather)
 weather_controller.panel.position=Vector2(320,80)
 weather_controller.menu.custom_minimum_size.x=220
 for control in weather_controller.panel.get_children(): control.add_theme_font_size_override("font_size",16)
 help.position=Vector2(320,48)
 help.add_theme_font_size_override("font_size",14)
 prompt.position=Vector2(320,127)
 status=Label.new()
 status.position=Vector2(320,158)
 status.add_theme_font_size_override("font_size",17)
 status.mouse_filter=Control.MOUSE_FILTER_IGNORE
 help.get_parent().add_child(status)
 notice=Label.new()
 notice.position=Vector2(300,610)
 notice.add_theme_font_size_override("font_size",20)
 notice.mouse_filter=Control.MOUSE_FILTER_IGNORE
 help.get_parent().add_child(notice)
 ready_village=true
 game._update_routines()
 update_climate()

func disable_cameras(node: Node) -> void:
 if node is Camera2D: node.enabled=false
 for child in node.get_children(): disable_cameras(child)

func setup_interiors() -> void:
 if game!=null: return
 game=preload("village_backend.gd").new()
 add_child(game)
 game.set_process(false)
 game.world.hide()
 game.ui.hide()
 var original=game.v07_home
 game.v07_home=preload("preview_home.gd").new()
 game.v07_home.life=game.life
 game.ui.add_child(game.v07_home)
 game.v07_home.home_action.connect(game._v07_home_action)
 original.queue_free()
 game.v07_home.hide()
 game.set_process(true)

func _plan_houses() -> void:
 var catalog: Array=JSON.parse_string(FileAccess.get_file_as_string("res://experiments/street3d/assets/trellis/catalog.json"))
 houses=[]
 building_catalog=[]
 room_ids=[]
 for entry in map_buildings:
  var source: Dictionary=catalog[int(entry.model)].duplicate(true)
  source.width=entry.width
  source.id=entry.id
  if not entry.get("portal",false):
   var key: String=source.file
   if not model_cache.has(key):
    model_cache[key]=load_model("res://experiments/street3d/assets/trellis/"+key)
    bounds_cache[key]=model_bounds(model_cache[key],Transform3D.IDENTITY)
    collect_materials(model_cache[key])
   var bounds: AABB=bounds_cache[key]
   entry["depth"]=bounds.size.z*float(entry.width)/maxf(bounds.size.x,.001)
   entry["shape"]=BUILDING_GEOMETRY.placement(MAP.ground(entry.door),float(entry.width),float(entry.depth),float(entry.get("angle",0)))
  building_catalog.append(source)
  houses.append({"c":MAP.ground(entry.door),"tan":Vector2.RIGHT,"church":false})
  room_ids.append(str(entry.id))

func _build_houses() -> void:
 for i in range(map_buildings.size()):
  var entry: Dictionary=building_catalog[i]
  if map_buildings[i].get("portal",false):
   entry.depth=0.0
   entry.door=[0,0]
   continue
  var key: String=entry.file
  var model: Node3D=model_cache[key].duplicate()
  var bounds: AABB=bounds_cache[key]
  var factor=float(entry.width)/maxf(bounds.size.x,.001)
  var center=bounds.position+bounds.size*.5
  var holder=Node3D.new()
  holder.add_child(model)
  holder.scale=Vector3.ONE*factor
  model.position-=Vector3(center.x,bounds.position.y,center.z)
  entry.width=bounds.size.x*factor
  entry.depth=bounds.size.z*factor
  var door=MAP.ground(map_buildings[i].door)
  var shape: Dictionary=map_buildings[i].shape
  var c: Vector2=shape.center
  houses[i].c=c
  entry.door=[shape.offset.x,shape.offset.y]
  holder.rotation.y=-float(shape.angle)
  building_solids.append(shape)
  holder.position=Vector3(c.x,height(c.x,c.y),c.y)
  holder.name="Building_"+str(i)
  world.add_child(holder)
  footprints.append(shape.rect.grow(.15))
  var lamp=OmniLight3D.new()
  lamp.position=door_position(i)+Vector3(0,1.7,-.4)
  lamp.light_color=Color(1,.64,.34)
  lamp.omni_range=4
  lamp.shadow_enabled=false
  world.add_child(lamp)
  lanterns.append(lamp)
 for i in range(houses.size()):
  if not map_buildings[i].get("portal",false): continue
  var origin=door_position(i)
  if can_walk(origin): continue
  var found=false
  for radius in range(1,7):
   for step in range(16):
    var point=origin+Vector3(cos(step*TAU/16),0,sin(step*TAU/16))*radius*.5
    if can_walk(point):
     houses[i].c=Vector2(point.x,point.z)
     found=true
     break
   if found: break
 # Authored doors are the single source of truth, including closely spaced homes.
 for i in range(houses.size()):
  var apron=MeshInstance3D.new()
  var mesh=BoxMesh.new()
  mesh.size=Vector3(1.0,.07,.65)
  apron.mesh=mesh
  var material=StandardMaterial3D.new()
  material.albedo_color=Color(.34,.31,.26)
  material.roughness=.94
  apron.material_override=material
  apron.rotation.y=-deg_to_rad(float(map_buildings[i].get("angle",0)))
  apron.position=door_position(i)+Vector3(0,-.025,-.35).rotated(Vector3.UP,apron.rotation.y)
  world.add_child(apron)

func height(_x: float,_z: float) -> float: return 0.0
func _build_water() -> void: pass
func _build_props() -> void: pass
func _build_fields() -> void:
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 box(st,Vector3(0,.3,0),Vector3(.018,.6,.018),Color(.5,.4,.17))
 box(st,Vector3(0,.62,0),Vector3(.06,.15,.04),Color(.73,.6,.3))
 var mesh=st.commit()
 mesh.surface_set_material(0,base_mat)
 var plants: Array=[]
 for area in [Rect2(1430,1342,286,191),Rect2(1780,1440,232,135)]:
  for y in range(int(area.position.y),int(area.end.y),8):
   for x in range(int(area.position.x),int(area.end.x),9):
    var p=MAP.ground(Vector2(x,y))
    plants.append([Transform3D(Basis().scaled(Vector3.ONE*rng.randf_range(.8,1.2)),Vector3(p.x,0,p.y)),Color(.65,.52,.26)])
 _multimesh(mesh,plants)

func road_dist(p: Vector2) -> float:
 var best=100.0
 for path in map_roads: best=minf(best,dist_to_polyline(p,path))
 return best
func _ground_color(p: Vector2,_h: float) -> Color:
 # Vertex channels carry blend weights, not baked colors. Geometry stays flat.
 var road=1.0-smoothstep(.65,1.85,road_dist(p)+color_noise.get_noise_2dv(p)*.35)
 var mp=MAP.map_point(p)
 var field=0.0
 for area in [Rect2(1430,1342,286,191),Rect2(1780,1440,232,135)]:
  var closest=mp.clamp(area.position,area.end)
  field=maxf(field,1.0-smoothstep(0,22,mp.distance_to(closest)))
 var square=(mp-Vector2(1250,812))/Vector2(250,180)
 var paving=1.0-smoothstep(.85,1.08,square.length()+color_noise.get_noise_2dv(p)*.055)
 var contact=1.0
 for entry in map_buildings:
  if entry.get("portal",false): continue
  var shape: Dictionary=entry.shape
  var local=(p-Vector2(shape.center)).rotated(-float(shape.angle))
  var half: Vector2=shape.half
  var edge=local.distance_to(local.clamp(-half,half))
  contact=minf(contact,.84+.16*smoothstep(0,.85,edge))
 return Color(road,field,paving,contact)
func _setup_materials() -> void:
 super._setup_materials()
 terrain_material.shader=preload("village_ground.gdshader")
 for pair in [["grass_tex","c_grass2.png"],["meadow_tex","c_meadow.png"],["dirt_tex","c_dirt.png"],["gravel_tex","c_gravel.png"],["soil_tex","c_plowed.png"]]:
  var path=PACK+"terrain/"+pair[1]
  var img: Image=load(path).get_image() if ResourceLoader.exists(path) else Image.load_from_file(path)
  img.generate_mipmaps()
  terrain_material.set_shader_parameter(pair[0],ImageTexture.create_from_image(img))
func _build_terrain() -> void:
 # Plaza, paths and lawns now share one surface: no floating oval or hard seam.
 super._build_terrain()
func _blocked(p: Vector2) -> bool:
 var mp=MAP.map_point(p)
 if not Rect2(15,15,game.world.world_size.x-30,game.world.world_size.y-30).has_point(mp): return true
 if road_dist(p)<2.2 or p.distance_to(MAP.ground(Vector2(1250,812)))<12: return true
 if Rect2(1400,1300,650,300).has_point(mp): return true
 for rect in footprints:
  if rect.grow(3.5).has_point(p): return true
 for i in range(houses.size()):
  var door=door_position(i)
  if p.distance_to(Vector2(door.x,door.z))<3.5: return true
 return false
func can_walk(p: Vector3) -> bool:
 var mp=to_map(p)
 if not Rect2(20,20,game.world.world_size.x-40,game.world.world_size.y-40).has_point(mp): return false
 var point=Vector2(p.x,p.z)
 for shape in building_solids:
  if BUILDING_GEOMETRY.contains(shape,point): return false
 for tree in tree_points:
  if point.distance_to(tree)<.32: return false
 return true

func safe_world(point: Vector2) -> Vector3:
 var at=to_world(point)
 var cell=nearest_walk_cell(Vector2(at.x,at.z))
 if navigation.is_in_boundsv(cell): return Vector3(cell.x*.5,.05,cell.y*.5)
 return door_position(0)
func map_route(from: Vector2,to: Vector2) -> PackedVector2Array:
 var a=MAP.ground(from)
 var b=MAP.ground(to)
 var start=nearest_walk_cell(a)
 var end=nearest_walk_cell(b)
 var result=PackedVector2Array()
 if not navigation.is_in_boundsv(start) or not navigation.is_in_boundsv(end): return result
 for point in navigation.get_point_path(start,end): result.append(MAP.map_point(point))
 return result
func install_npc_navigation() -> void:
 # NPC collision queries use 32px cells; mark from the exact 3D footprints.
 var grid=game.world.nav_grid
 for y in range(grid.region.size.y):
  for x in range(grid.region.size.x): grid.set_point_solid(Vector2i(x,y),not can_walk(to_world(Vector2(x*32+16,y*32+16))))
 for npc in game.villagers:
  npc.process_mode=Node.PROCESS_MODE_ALWAYS
  # Map pixels use a different scale from the old 2D rendering; compensate
  # the global walk multiplier without changing saved NPC identity/settings.
  npc.walk_speed=float(npc.data.get("walk_speed",65))*.36
  npc.set_path_solver(Callable(self,"map_route"))
  npc.walk_validator=func(point: Vector2): return can_walk(to_world(point))
  npc.position=to_map(safe_world(npc.position))
  npc.route=map_route(npc.position,npc.destination) if npc.position.distance_to(npc.destination)>5 else PackedVector2Array()
  npc.route_index=0

func build_npc_views() -> void:
 for npc in game.villagers:
  var sprite=Sprite3D.new()
  sprite.billboard=BaseMaterial3D.BILLBOARD_ENABLED
  sprite.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
  sprite.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
  sprite.shaded=true
  sprite.pixel_size=LEGACY_PIXEL_SIZE if SHARED.actor_for(npc.data).is_empty() else HQ_PIXEL_SIZE
  world.add_child(sprite)
  var label=Label3D.new()
  label.text=str(npc.data.name)
  label.font_size=25
  label.pixel_size=.012
  label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
  label.no_depth_test=false
  world.add_child(label)
  var animation3d=SHARED.new()
  animation3d.actor=SHARED.actor_for(npc.data)
  npc_views.append({"npc":npc,"sprite":sprite,"label":label,"animation":animation3d,"last":npc.position,"direction":Vector3(0,0,1)})
func update_npc_views(delta: float) -> void:
 for view in npc_views:
  var npc=view.npc
  var sprite: Sprite3D=view.sprite
  sprite.visible=npc.visible and not bool(npc.data.get("inside",false)) and not bool(npc.data.get("dead",false))
  view.label.visible=sprite.visible
  if not sprite.visible: view.last=npc.position; continue
  var motion: Vector2=npc.position-view.last
  if motion.length()>.01: view.direction=Vector3(motion.x,0,motion.y).normalized()
  view.last=npc.position
  sprite.position=to_world(npc.position)
  view.label.position=sprite.position+Vector3(0,ADULT_HEIGHT+.25,0)
  var anim=view.animation
  if not str(anim.actor).is_empty():
   anim.update(npc.data,delta,motion,npc.bubble_timer>0,npc.public_seat_active)
   var relative=cam.basis.inverse()*view.direction
   anim.facing=ANIMATION.direction(Vector2(relative.x,-relative.y),anim.facing)
   var info: Dictionary=SHARED.info(anim.actor,anim.clip)
   if not info.is_empty():
    var frame: int=anim.frame_index()
    sprite.texture=SHARED.texture(anim.actor,anim.clip,frame)
    sprite.hframes=PAGES.columns(info,frame)
    sprite.vframes=8
    sprite.frame=anim.facing*sprite.hframes+PAGES.local_frame(info,frame)
    var foot: Vector2=anim.anchor()
    sprite.offset=Vector2(64-foot.x,foot.y-64)
  else:
   sprite.texture=npc.sprite.texture
   sprite.hframes=npc.sprite.hframes
   sprite.vframes=npc.sprite.vframes
   sprite.frame=npc.sprite.frame
   sprite.offset=Vector2(0,28)

func update_climate() -> void:
 if weather_controller==null: return
 if weather_override:
  game.climate.rain=weather_controller.intensity
  game.climate.wind=weather_controller.wind
  game.climate.fog=weather_controller.cloud*.3
  game.climate.snowfall=0.0
  game.weather=str(weather_controller.PRESETS[weather_controller.mode].name)
 else:
  var rain_amount: float=game.climate.rain
  var cloud_amount=maxf(game.climate.clouds,maxf(game.climate.fog,minf(.95,rain_amount*.8)))
  var thunder=rain_amount>.7 and game.climate.wind>.65
  var mode=5 if thunder else (4 if game.climate.wind>.8 else (3 if rain_amount>.7 else (2 if rain_amount>.05 else (1 if cloud_amount>.25 else 0))))
  weather_controller.mode=mode
  weather_controller.menu.select(mode)
  weather_controller.external_climate={"rain":rain_amount,"wind":game.climate.wind,"cloud":cloud_amount,"thunder":thunder}
  weather_controller.flash_button.disabled=not thunder
  snow_target=clampf(float(game.climate.snow_cover),0,1)
 if previous_weather!=weather_controller.mode:
  previous_weather=weather_controller.mode
  routine_timer=6
 if automatic_weather!=null: automatic_weather.text="Mevsim: otomatik" if not weather_override else "Mevsime dön"

func _process(delta: float) -> void:
 if not ready_village: return
 if not is_instance_valid(observed_world) or observed_world!=game.world:
  set_process(false)
  call_deferred("rebuild_presentation")
  return
 if npc_views.size()!=game.villagers.size() or npc_views.any(func(v): return not is_instance_valid(v.npc) or v.npc not in game.villagers):
  for view in npc_views: view.sprite.queue_free(); view.label.queue_free()
  npc_views.clear()
  clicked_npc=-1
  install_npc_navigation()
  build_npc_views()
 game.player.position=to_map(actor.position)
 hour=game.minute/60.0
 update_climate()
 routine_timer+=delta
 if routine_timer>=5:
  routine_timer=0
  game._update_routines()
 sync_interior()
 if not ui_busy():
  super._process(delta)
  actor.position.y=.05
 else: mouse_route.clear(); destination_marker.hide()
 update_npc_views(delta)
 if not indoors:
  var door=nearest_door()
  prompt.text="E · "+str(map_buildings[door].name)+" · Kapıyı kullan" if door>=0 else ""
  status.text="KARAKUYU · %d bina · %d köylü · %02d:%02d"%[map_buildings.filter(func(e): return not e.get("portal",false)).size(),npc_views.size(),int(game.minute/60),int(game.minute)%60]
  if clicked_npc>=0 and mouse_route.is_empty():
   var npc=game.villagers[clicked_npc]
   if npc.position.distance_to(game.player.position)<85: game.life.quick.person(int(npc.data.id))
   clicked_npc=-1
 notice_left=maxf(0,notice_left-delta)
 notice.visible=notice_left>0
func ui_busy() -> bool:
 return game._dialog_active() or game.life.quick.visible or game.life.panel.visible or game.v07_hub.visible or game.v08_panel.visible or game.life.village_map.visible or game.utility_popup.visible
func _update_sun() -> void:
 super._update_sun()
 if grass_material!=null:
  grass_material.set_shader_parameter("snow",snow)
  grass_material.set_shader_parameter("wet",wet)
 help.text="SOL TIK: yürü / kişi / kapı · E: kapıyı kullan · Sağ sürükle: kamera · Space: karakter · Q/Z: döndür · Tekerlek: zoom"
func _input(event: InputEvent) -> void:
 if handle_camera_input(event): return
 if not ready_village or indoors or ui_busy(): return
 if event is InputEventKey and event.pressed and not event.echo:
  if event.physical_keycode==KEY_N:
   var next=23*60 if hour>6 and hour<18 else 9*60
   game._advance_time(fposmod(float(next)-game.minute,1440.0))
   hour=game.minute/60.0
   game._update_routines()
   get_viewport().set_input_as_handled()
   return
  if event.physical_keycode in [KEY_ESCAPE,KEY_T,KEY_R,KEY_K,KEY_P]: return
 if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
  var hovered=get_viewport().gui_get_hovered_control()
  if hovered!=null and hovered.mouse_filter!=Control.MOUSE_FILTER_IGNORE: return
  clicked_npc=-1
  for i in range(npc_views.size()):
   var view=npc_views[i]
   if not view.sprite.visible: continue
   var screen=cam.unproject_position(view.sprite.position+Vector3(0,ADULT_HEIGHT*.5,0))
   if screen.distance_to(event.position)<25:
    clicked_npc=i
    clicked_door=-1
    var p=MAP.ground(view.npc.position)
    set_mouse_destination(p)
    get_viewport().set_input_as_handled()
    return
 super._input(event)
func enter_house(index: int) -> void:
 if indoors or index<0 or index>=map_buildings.size(): return
 active_door=index
 mouse_route.clear()
 destination_marker.hide()
 game.player.position=to_map(actor.position)
 var entry: Dictionary=map_buildings[index]
 var result: Dictionary
 if game.life.properties.can_enter(entry.id): result=game.life.enter(entry.id)
 elif not str(entry.visit).is_empty(): result=game.life.visits.interact(entry.visit)
 else: result={"ok":false,"reason":"Bu bina için kullanılabilir bir giriş yok."}
 if not result.get("ok",false) or not game.inside_home:
  notice.text=str(result.get("reason",""))
  notice_left=5
 sync_interior()
func sync_interior() -> void:
 if indoors==game.inside_home: return
 indoors=game.inside_home
 svc.visible=not indoors
 help.get_parent().visible=not indoors
 sub.render_target_update_mode=SubViewport.UPDATE_DISABLED if indoors else SubViewport.UPDATE_ALWAYS
 if not indoors:
  if active_door>=0: actor.position=door_position(active_door)
  target=actor.position
  _update_cam(true)
func _exit_tree() -> void:
 for model in model_cache.values(): model.free()

func tree_candidates() -> Array[Vector2]:
 var points: Array[Vector2]=[]
 var decor=preload("res://scripts/life/WorldDecor.gd")
 for entry in decor.entries(region):
  if entry.get("type","")!="tree" or game.world._visual_hidden(str(entry.key)): continue
  points.append(MAP.ground(decor.position(entry,game.world.authored_visual_overrides)))
 return points

func rebuild_presentation() -> void:
 var replacement=load("res://experiments/street3d/main_village.gd").new()
 replacement.game=game
 game.bridge=null
 game.reparent(replacement)
 game=null
 get_parent().add_child(replacement)
 if get_tree().current_scene==self: get_tree().current_scene=replacement
 queue_free()

func use_natural_weather() -> void:
 weather_override=false
 game.weather=game._weather_for_day()
 # Restore seasonal targets while preserving accumulated wetness/snow cover.
 var targets: Dictionary=game.climate._targets(game.day,game._season(),game.weather)
 for key in ["rain","snowfall","wind","fog","clouds"]: game.climate.set(key,targets[key])
 update_climate()

func _setup_view() -> void:
 super._setup_view()
 # WebGL drivers may reject the multisampled 3D back buffer. The native
 # renderer keeps MSAA; the browser uses full-resolution linear rendering.
 if OS.has_feature("web"): sub.msaa_3d=Viewport.MSAA_DISABLED

func move_player(input: Vector2,delta: float) -> void:
 super.move_player(input,delta*WALK_SPEED/4.5)

func _leaf_mesh() -> ArrayMesh:
 return preload("village_trees.gd").leaf_mesh(leaf_material)
func _build_trees() -> void:
 leaf_material.shader=preload("tree_foliage.gdshader")
 preload("textured_village_trees.gd").build(self)
 grass_material=preload("village_grass.gd").build(self)

func track_player_camera(_delta: float) -> void:
 if camera_follow_held: target=actor.position

func handle_camera_input(event: InputEvent) -> bool:
 # Releases must be seen even over a menu, or after entering a house.
 if event is InputEventKey and event.physical_keycode==KEY_SPACE:
  if not event.pressed:
   camera_follow_held=false
   return false
  if not ready_village or indoors or ui_busy(): return false
  var focus=get_viewport().gui_get_focus_owner()
  if focus is LineEdit or focus is TextEdit: return false
  camera_follow_held=true
  camera_dragging=false
  target=actor.position
  _update_cam(true)
  get_viewport().set_input_as_handled()
  return true
 if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE]:
  if not event.pressed:
   camera_dragging=false
   return false
  if not ready_village or indoors or ui_busy() or camera_follow_held: return false
  var hover=get_viewport().gui_get_hovered_control()
  if hover!=null and hover.mouse_filter!=Control.MOUSE_FILTER_IGNORE: return false
  camera_dragging=true
  get_viewport().set_input_as_handled()
  return true
 if event is InputEventMouseMotion and camera_dragging:
  if indoors or ui_busy() or camera_follow_held:
   camera_dragging=false
   return false
  var right=Vector3(cam.basis.x.x,0,cam.basis.x.z).normalized()
  var forward=Vector3(-cam.basis.z.x,0,-cam.basis.z.z).normalized()
  var units=cam.size/maxf(1,get_viewport().get_visible_rect().size.y)
  target-=right*event.relative.x*units
  target+=forward*event.relative.y*units*2.0
  _update_cam(true)
  get_viewport().set_input_as_handled()
  return true
 return false

func _notification(what: int) -> void:
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
  camera_follow_held=false
  camera_dragging=false
