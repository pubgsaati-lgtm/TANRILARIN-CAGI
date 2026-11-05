extends Node2D
## Bounded pooled lights; partitions and closed doors cast indoor shadows.
const VISUALS = preload("res://scripts/visual/MainVisuals.gd")
const EFFECTS = preload("res://scripts/life/InteriorEffects.gd")
const FLOORPLAN = preload("res://scripts/life/FloorplanRooms.gd")
const LAYOUT_INTERVAL := 0.25
var room
var windows: Array[PointLight2D] = []
var effects: Array[PointLight2D] = []
var fire: PointLight2D
var occluders: Node2D
var signature := ""
var layout_wait := 0.0
var source_items: Array[Dictionary] = []
var hearth: Dictionary = {}
var was_visible := false
var surface_nodes: Array[CanvasItem] = []
var night_veil: Node2D
var night_darkness := 0.0

func lamp(radius: float, tint: Color, height: float) -> PointLight2D:
	var light := PointLight2D.new()
	VISUALS.configure_lamp(light,radius)
	light.range_item_cull_mask = 2
	light.color = tint
	light.height = height
	light.enabled = false
	add_child(light)
	return light

func setup(home) -> void:
	room = home
	signature = ""
	layout_wait = 0.0
	if not windows.is_empty(): return
	for x in [466,756]:
		var light := lamp(2.6,Color("fff0cc"),85)
		light.position = Vector2(x,175)
		windows.append(light)
	fire = lamp(1.8,Color("ffad63"),35)
	for index in 16: effects.append(lamp(0.9,Color("ffd19a"),24))
	occluders = Node2D.new()
	add_child(occluders)
	night_veil = preload("res://scripts/visual/InteriorNightVeil.gd").new()
	add_child(night_veil)

func active_light_count() -> int:
	var count := 0
	for light in windows+effects+[fire]:
		if light!=null and light.enabled: count += 1
	return count

func _process(delta: float) -> void:
	if room==null: return
	if not room.is_visible_in_tree():
		for light in windows+effects+[fire]: light.enabled = false
		was_visible = false
		return
	if not was_visible: layout_wait = 0.0
	was_visible = true
	layout_wait -= delta
	if layout_wait<=0.0:
		layout_wait = LAYOUT_INTERVAL
		refresh_layout()
	var minute := 720.0
	if room.life!=null and room.life.game!=null: minute = float(room.life.game.minute)
	var daylight := maxf(0.0,sin((fposmod(minute,1440.0)-360.0)/720.0*PI))
	# Modulate only drawn room artwork; child UI remains at full brightness.
	room.self_modulate = Color.WHITE
	night_darkness = lerpf(0.78,0.0,daylight)
	if room.get("floorplan_id")!=null and FLOORPLAN.floor_data(room).get("presentation",{}).has("night_backplate"):
		night_darkness = lerpf(0.12,0.0,daylight)
	for surface in surface_nodes:
		if not is_instance_valid(surface): continue
		surface.light_mask = 2
		surface.self_modulate = Color.WHITE
	var floor_windows: Array = [[466,175],[756,175]]
	if room.get("floorplan_id")!=null and not str(room.get("floorplan_id")).is_empty():
		floor_windows = FLOORPLAN.floor_data(room).get("windows",floor_windows)
	for index in windows.size():
		var light: PointLight2D = windows[index]
		light.enabled = index<floor_windows.size()
		if index<floor_windows.size(): light.position = Vector2(floor_windows[index][0],floor_windows[index][1])
		light.energy = lerpf(0.06,0.30,daylight)
		light.color = Color("9fbbdf").lerp(Color("fff0cc"),daylight)
	fire.enabled = not hearth.is_empty() and room.fire_lit
	if not hearth.is_empty(): fire.position = Vector2(hearth.x,hearth.y)+Vector2(0,12)
	fire.energy = 0.5+sin(room.effect_time*13)*0.035+sin(room.effect_time*23)*0.02
	for index in effects.size():
		var light: PointLight2D = effects[index]
		light.enabled = index<source_items.size() and EFFECTS.active(source_items[index],room.fire_lit)
		if index>=source_items.size(): continue
		var item: Dictionary = source_items[index]
		var effect: Dictionary = item.effect
		var offset := Vector2(float(effect.x),float(effect.y))*Vector2(-1 if item.get("flip_x",false) else 1,-1 if item.get("flip_y",false) else 1)
		light.position = Vector2(item.x,item.y)+offset.rotated(deg_to_rad(float(item.get("angle",0))))
		var is_fire: bool = effect.kind=="fire"
		light.texture_scale = (1.5 if is_fire else 0.8)*clampf(float(effect.scale),0.25,2.0)
		light.energy = clampf(float(effect.get("intensity",1.0)),0.0,5.0)*(0.42 if is_fire else 0.22)*(1.0+sin(room.effect_time*13+index*1.7)*0.06)
	var points := PackedVector4Array()
	for light in windows+effects+[fire]:
		if not light.enabled: continue
		var radius: float = 220.0 if light in windows else (260.0 if light==fire else 180.0*light.texture_scale/0.8)
		points.append(Vector4(light.position.x,light.position.y,radius,0.32 if light in windows else 0.9))
	var count: int = points.size()
	points.resize(20)
	night_veil.material.set_shader_parameter("darkness",night_darkness)
	night_veil.material.set_shader_parameter("source_count",count)
	night_veil.material.set_shader_parameter("sources",points)

func refresh_layout() -> void:
	# Furniture is mutable; bounded polling catches edits and room switches without
	# hashing all furniture on every rendered frame or changing gameplay ownership.
	# Surface instances may appear after the room's first draw.
	surface_nodes.clear()
	for child in room.get_children():
		if child is CanvasItem and (child.name=="InteriorBackplate" or str(child.name).begins_with("ImportedSurface_")): surface_nodes.append(child)
	var walls: Array = room.interior_walls()
	var next: String = preload("res://scripts/life/FurnitureSeats.gd").layout_signature(room.furniture)+str(room.building_kind())+str(walls.hash())
	if next==signature: return
	signature = next
	source_items.clear()
	hearth = {}
	for child in occluders.get_children():
		occluders.remove_child(child)
		child.queue_free()
	for item in room.furniture:
		var effect: Dictionary = item.get("effect",{})
		if effect.get("kind","") in ["candle","fire","light"] and effect.get("enabled",false):
			if source_items.size()<effects.size(): source_items.append(item)
		elif effect.is_empty() and (int(item.get("type",-1))==4 or item.get("behavior","")=="fireplace"):
			if hearth.is_empty(): hearth = item
		if int(item.get("type",-1))==7 or not item.get("solid",true): continue
		var rect: Rect2 = room._item_rect(item)
		var foot := Rect2(Vector2(rect.position.x,rect.end.y-12),Vector2(rect.size.x,12))
		VISUALS.occluder(occluders,foot)
	for wall in walls: VISUALS.occluder(occluders,wall)
