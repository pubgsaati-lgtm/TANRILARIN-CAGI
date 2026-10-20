extends Node2D
## Demo controller only. VISUAL_KIT itself never owns host mechanics.
const VISUAL=preload("res://VISUAL_KIT/character/CharacterVisual.tscn")
const FACTORY=preload("res://VISUAL_KIT/world/interiors/InteriorFactory.gd")
var climate: Node2D
var village: Node2D
var room: Node2D
var player: CharacterBody2D
var visual: Node2D
var camera: Camera2D
var hud: CanvasLayer
var inventory: Node
var npcs: Array[Dictionary]=[]
var indoors: bool=false
var blocked_by_ui: bool=false
var return_position:=Vector2.ZERO
var current_building: String=""
var target_zoom: float=.72
var elapsed: float=0
var hp: float=100.0
var mp: float=80.0
var interaction_time: float=0
var transition: ColorRect
var transitioning: bool=false
var region_name: String="KARAKANDİL · KÖY MEYDANI"

func _ready() -> void:
	_setup_inputs()
	climate=preload("res://VISUAL_KIT/world/Environment.tscn").instantiate()
	add_child(climate)
	village=preload("res://VISUAL_KIT/world/Village.tscn").instantiate()
	village.climate=climate
	add_child(village)
	player=CharacterBody2D.new()
	player.name="Player"
	player.position=Vector2(0,190)
	var collision:=CollisionShape2D.new()
	var shape:=CircleShape2D.new()
	shape.radius=12
	collision.shape=shape
	collision.position=Vector2(0,-6)
	player.add_child(collision)
	visual=VISUAL.instantiate()
	player.add_child(visual)
	village.actors.add_child(player)
	camera=Camera2D.new()
	camera.position=player.position+Vector2(0,-200/target_zoom)
	camera.zoom=Vector2.ONE*target_zoom
	camera.position_smoothing_enabled=true
	camera.position_smoothing_speed=5.0
	add_child(camera)
	_spawn_npc(Vector2(-170,65),"villager","Meryem",0)
	_spawn_npc(Vector2(170,200),"villager","Elif",2)
	_spawn_npc(Vector2(90,390),"child","Aras",4)
	_spawn_npc(Vector2(-210,340),"child","Duru",6)
	inventory=preload("res://VISUAL_KIT/inventory/InventoryModel.gd").new()
	add_child(inventory)
	inventory.seed_demo()
	inventory.equipment_changed.connect(visual.set_equipment)
	visual.set_equipment(inventory.get_equipment())
	hud=preload("res://VISUAL_KIT/ui/Hud.tscn").instantiate()
	add_child(hud)
	hud.setup(inventory)
	hud.set_region(region_name)
	hud.set_vitals(hp,100,mp,80)
	hud.time_requested.connect(_toggle_time)
	hud.weather_requested.connect(climate.set_weather)
	hud.season_requested.connect(func():climate.set_season((climate.season+1)%4))
	hud.ability_requested.connect(_ability)
	hud.panel_toggled.connect(func(value:bool):blocked_by_ui=value)
	climate.environment_changed.connect(_environment_changed)
	_environment_changed(climate.hour,climate.weather,climate.season)
	_setup_transition()
	hud.set_context("WASD · Yürü   Shift · Koş   E · Etkileşim   I · Envanter   F1 · Yardım")
	if "--capture" in OS.get_cmdline_user_args():
		call_deferred("_capture_sequence")

func _setup_inputs() -> void:
	var keys: Dictionary={
		"move_left":[KEY_A,KEY_LEFT],"move_right":[KEY_D,KEY_RIGHT],
		"move_up":[KEY_W,KEY_UP],"move_down":[KEY_S,KEY_DOWN],
		"run":[KEY_SHIFT],"interact":[KEY_E],"attack":[KEY_SPACE],
		"toggle_day":[KEY_N],"toggle_rain":[KEY_R],"season":[KEY_T],
		"death":[KEY_K],"revive":[KEY_L]
	}
	for action: String in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for code: int in keys[action]:
			var event:=InputEventKey.new()
			event.physical_keycode=code
			if not InputMap.action_has_event(action,event):
				InputMap.action_add_event(action,event)

func _spawn_npc(pos: Vector2,kind: String,title: String,phase: float) -> void:
	var npc:=Node2D.new()
	npc.position=pos
	npc.name=title
	var appearance: Node2D=VISUAL.instantiate()
	npc.add_child(appearance)
	village.actors.add_child(npc)
	appearance.set_actor_style(kind)
	npcs.append({"node":npc,"visual":appearance,"origin":pos,"phase":phase,"title":title})

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	elapsed+=delta
	interaction_time=maxf(0,interaction_time-delta)
	var direction:=Vector2.ZERO
	if not blocked_by_ui and not transitioning and visual.current_action!="death":
		direction=Input.get_vector("move_left","move_right","move_up","move_down")
	var running: bool=Input.is_action_pressed("run")
	player.velocity=direction*(245 if running else 145)
	player.move_and_slide()
	visual.set_motion(player.velocity,running)
	if indoors:
		camera.position=Vector2(0,-95) if target_zoom<=1.0 else player.position+Vector2(0,-100/maxf(camera.zoom.x,.65))
		if not transitioning and player.position.y>260 and absf(player.position.x)<100:
			_leave_interior()
	else:
		camera.position=player.position+Vector2(0,-200/maxf(camera.zoom.x,.65))
	camera.zoom=camera.zoom.lerp(Vector2.ONE*target_zoom,1.0-exp(-delta*8))
	climate.follow_camera(camera.global_position)
	if not indoors:
		for npc: Dictionary in npcs:
			var phase: float=npc.phase
			var p: Vector2=npc.origin+Vector2(sin(elapsed*.22+phase)*72,cos(elapsed*.17+phase)*32)
			var velocity: Vector2=(p-npc.node.position)/delta
			npc.node.position=p
			npc.visual.set_motion(velocity,false)
	if interaction_time<=0:
		_update_context()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_day"):
		_toggle_time()
	elif event.is_action_pressed("toggle_rain"):
		climate.set_weather("clear" if climate.weather=="rain" else "rain")
	elif event.is_action_pressed("season"):
		climate.set_season((climate.season+1)%4)
	elif event.is_action_pressed("interact") and not blocked_by_ui:
		_interact()
	elif event.is_action_pressed("attack") and not blocked_by_ui:
		_ability(0)
	elif event.is_action_pressed("death"):
		_ability(2)
	elif event.is_action_pressed("revive"):
		_ability(3)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:
			target_zoom=minf(1.6,target_zoom+.1)
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
			target_zoom=maxf(.65,target_zoom-.1)
	elif event is InputEventKey and event.pressed:
		if event.keycode==KEY_F11:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
		elif event.keycode==KEY_F1:
			_show_message("WASD · Yürü | Shift · Koş | E · Gir/konuş | Space · Saldır | N · Gece | R · Yağmur | T · Mevsim | K/L · Öl/diril",10)
		elif event.keycode==KEY_ESCAPE:
			if indoors:
				_leave_interior()

func _toggle_time() -> void:
	climate.set_time(23.0 if climate.hour<20 else 13.0)

func _environment_changed(hour: float,weather: String,season: int) -> void:
	if not hud:
		return
	var names: Dictionary={"clear":"Açık","rain":"Yağmur","snow":"Kar","fog":"Sis","storm":"Fırtına"}
	var seasons:=["İlkbahar","Yaz","Sonbahar","Kış"]
	hud.set_environment("%02d:%02d"%[int(hour),int(fmod(hour,1)*60)],names.get(weather,weather),seasons[season])
	hud.set_status("Sığınakta" if indoors else ("Islak" if weather in ["rain","storm"] else ("Soğuk" if season==3 else "")))

func _ability(index: int) -> void:
	if transitioning:
		return
	match index:
		0:
			if visual.current_action!="death":
				visual.play_action("attack")
				mp=maxf(0,mp-4)
		1: _interact()
		2:
			visual.play_action("death")
			hp=0
		3:
			visual.reset()
			hp=100
			mp=80
	hud.set_vitals(hp,100,mp,80)

func _nearest_door() -> Dictionary:
	for door: Dictionary in village.doors:
		if player.position.distance_to(door.position)<95:
			return door
	return {}

func _update_context() -> void:
	if indoors:
		var exit: Vector2=room.get_meta("exit",Vector2(0,270))
		hud.set_context("E · Köy meydanına dön" if player.position.distance_to(exit)<110 else region_name+"   ·   Eşyalara yaklaş ve E'ye bas")
		return
	var door:=_nearest_door()
	if not door.is_empty():
		hud.set_context("E · "+door.title+" — içeri gir")
		return
	for npc: Dictionary in npcs:
		if player.position.distance_to(npc.node.position)<75:
			hud.set_context("E · "+npc.title+" ile konuş")
			return
	hud.set_context("WASD · Yürü   Shift · Koş   E · Etkileşim   I · Envanter   N · Gece/gündüz")

func _interact() -> void:
	if transitioning or visual.current_action=="death":
		return
	if indoors:
		if player.position.distance_to(room.get_meta("exit",Vector2(0,270)))<110:
			_leave_interior()
		else:
			visual.play_action("interact")
			_show_message("Mum ışığında bir an dinleniyorsun.",3)
			hp=minf(hp+10,100)
			hud.set_vitals(hp,100,mp,80)
		return
	var door:=_nearest_door()
	if not door.is_empty():
		_enter_interior(door)
		return
	visual.play_action("interact")
	for npc: Dictionary in npcs:
		if player.position.distance_to(npc.node.position)<75:
			_show_message(npc.title+": “Akşam çökerken kandiller birer birer yanar.”",4)
			return
	_show_message("Köyün altı kapısı da açık. Bir kapıya yaklaş ve E'ye bas.",4)

func _show_message(text: String,duration: float) -> void:
	interaction_time=duration
	hud.set_context(text)

func _setup_transition() -> void:
	var layer:=CanvasLayer.new()
	layer.layer=20
	add_child(layer)
	transition=ColorRect.new()
	transition.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	transition.color=Color(0,0,0,0)
	transition.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layer.add_child(transition)

func _fade(alpha: float) -> void:
	var tween:=create_tween()
	tween.tween_property(transition,"color:a",alpha,.2)
	await tween.finished

func _enter_interior(door: Dictionary) -> void:
	transitioning=true
	await _fade(1)
	return_position=player.global_position
	current_building=door.kind
	region_name=door.title.to_upper()
	hud.set_region(region_name)
	player.reparent(self)
	village.visible=false
	village.process_mode=Node.PROCESS_MODE_DISABLED
	room=FACTORY.new().create_room(door.kind,42)
	add_child(room)
	player.reparent(room.get_node("Actors"))
	player.position=room.get_meta("spawn",Vector2(0,150))
	indoors=true
	climate.set_indoor(true)
	target_zoom=1.0
	camera.position=Vector2(0,-95)
	camera.reset_smoothing()
	await _fade(0)
	transitioning=false

func _leave_interior() -> void:
	if transitioning:
		return
	transitioning=true
	await _fade(1)
	player.reparent(village.actors)
	player.global_position=return_position+Vector2(0,20)
	room.queue_free()
	room=null
	village.visible=true
	village.process_mode=Node.PROCESS_MODE_INHERIT
	indoors=false
	current_building=""
	region_name="KARAKANDİL · KÖY MEYDANI"
	hud.set_region(region_name)
	climate.set_indoor(false)
	target_zoom=.72
	camera.position=player.position+Vector2(0,-200/target_zoom)
	camera.reset_smoothing()
	await _fade(0)
	transitioning=false

func _capture_sequence() -> void:
	await get_tree().create_timer(2).timeout
	var folder: String=ProjectSettings.globalize_path("res://screenshots")
	DirAccess.make_dir_recursive_absolute(folder)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder+"/01_village_day.png")
	climate.set_time(23)
	climate.set_weather("rain")
	await get_tree().create_timer(1).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder+"/02_village_rain.png")
	await _enter_interior(village.doors[2])
	await get_tree().create_timer(1).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder+"/03_lodge_interior.png")
	await _leave_interior()
	climate.set_time(13)
	climate.set_season(3)
	climate.set_weather("snow")
	await get_tree().create_timer(1).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder+"/04_winter.png")
	climate.set_time(14)
	climate.set_season(2)
	climate.set_weather("clear")
	inventory.move_item("bag",0,"armor")
	inventory.move_item("bag",1,"cape")
	inventory.move_item("bag",2,"weapon")
	hud.toggle_panel("inventory")
	await get_tree().create_timer(.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder+"/05_inventory.png")
	hud.toggle_panel("inventory")
	target_zoom=1.4
	await get_tree().create_timer(1.2).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder+"/06_equipment_closeup.png")
	print("CAPTURE_COMPLETE")
	get_tree().quit()
