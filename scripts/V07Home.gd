extends Control

signal home_action(action_name: String, payload: Dictionary)
const SKIN = preload("res://scripts/V08Skin.gd")
const IMPORTED = preload("res://scripts/visual/ImportedMaterials.gd")
const ART = preload("res://scripts/CottageInteriorArt.gd")
const FLOORPLANS = preload("res://scripts/life/FloorplanRooms.gd")
var floorplan_id: String = ""
var current_floor: int = 0
var atmosphere: Node
const BUILDINGS = preload("res://scripts/life/BuildingInteriors.gd")
const CHARACTER = preload("res://scripts/CharacterVisual.gd")
const INTERIOR_LAYERS = preload("res://scripts/life/InteriorObjects.gd")
const LAMPS = preload("res://scripts/life/InteriorLamps.gd")
const ROOM := Rect2(165,115,950,500)
var ENTRY := Vector2(640,565)
const NAMES := ["Yatak","Koltuk","Sandalye","Masa","Ocak","Sandık","Kitaplık","Halı","Kiler","Minder"]
const VERBS := ["Uyku saatini seç","Otur","Otur","Yaz / oku","Yak / söndür","Sandığı aç","Kitapları incele","Dinlen","Kileri aç","Otur"]
# Physical personal space for real interior actors; furniture/collision geometry
# remains in walkable(). Foot positions, not sprite rectangles, are authoritative.
const PLAYER_BODY_RADIUS: float = 12.0
const GUEST_BODY_RADIUS: float = 12.0
var requesting_floor: Array=[]
var seats = preload("res://scripts/life/FurnitureSeats.gd").new()
var furniture: Array[Dictionary] = []
var material_backplate: Node2D
var material_lighting: Node2D
var guest_routes: Dictionary = {}
# Shared AStar room grid (regenerated only when the layout/collision changes).
var guest_nav_grid: AStarGrid2D = null
var guest_nav_signature: String = ""
var imported_room_id: String = ""
var imported_generation: int = -1
var next_low_fps_log_ms: int = 0
# _draw reads this snapshot instead of recomputing and reassigning all guests.
var guest_frame: Array = []
var selected: int = -1
var dragging: bool = false
var drag_delta := Vector2.ZERO
var drag_original: Dictionary = {}
var status: Label
var building_title: Label
var building_address: Label
var furniture_option: OptionButton
var edit_tools: HBoxContainer
var edit_button: Button
var use_button: Button
var walk_hint: Label
var actor_position := ENTRY
var facing: int = 0
var animation_time: float = 0.0
var effect_time: float = 0.0
var route_warning := ""
var animation_frame: int = 0
var editing: bool = false
var seated: bool = false
var founder_animation = preload("res://scripts/visual/FounderAnimation.gd").new()
var guest_sitting: Dictionary = {}
var guest_seat_visuals: Dictionary = {}
var actor_visual := ENTRY
var fire_lit: bool = false
var chest_open: bool = false
var opened_chest: int = -1
var feedback_seconds: float = 0.0
var life
var guest_positions: Dictionary = {}
var guest_facing: Dictionary = {}
var guest_frames: Dictionary = {}
var guest_animations: Dictionary = {}

func button(parent: Node, caption: String, callback: Callable) -> Button:
	var result := Button.new()
	result.text = caption
	result.custom_minimum_size.y = 36
	result.focus_mode = Control.FOCUS_NONE
	SKIN.button(result)
	result.pressed.connect(callback)
	parent.add_child(result)
	return result

func label_at(message: String, area: Rect2, font_size: int, color: Color) -> Label:
	var result := Label.new()
	result.text = message
	result.position = area.position
	result.size = area.size
	result.clip_text = true
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.add_theme_font_size_override("font_size",font_size)
	result.add_theme_color_override("font_color",color)
	add_child(result)
	return result

func _ready() -> void:
	name = "HomeInterior"
	material_backplate = preload("res://scripts/visual/InteriorBackplate.gd").new()
	light_mask = 2
	material_backplate.name = "InteriorBackplate"
	material_backplate.show_behind_parent = true
	add_child(material_backplate)
	material_lighting = preload("res://scripts/visual/InteriorLighting.gd").new()
	add_child(material_lighting)
	material_lighting.setup(self)
	atmosphere = preload("res://scripts/visual/InteriorAtmosphere.gd").new()
	add_child(atmosphere)
	atmosphere.setup(self)
	size = Vector2(1280,720)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	building_title = label_at("TAŞ VE AHŞAP EV",Rect2(36,22,520,34),24,SKIN.GOLD_LIGHT)
	building_address = label_at("KARAKUYU  /  KURUCUNUN EVİ",Rect2(538,24,410,24),12,SKIN.MUTED)
	var close := button(self,"EVDEN ÇIK · ESC",func(): home_action.emit("exit",{}))
	close.position = Vector2(1030,22)
	close.size = Vector2(214,38)
	status = label_at("",Rect2(180,66,925,22),13,SKIN.CREAM)
	edit_button = button(self,"F · DÜZENLE",toggle_edit)
	edit_button.position = Vector2(36,655)
	edit_button.size = Vector2(170,36)
	use_button = button(self,"E · ETKİLEŞİM",interact)
	use_button.position = Vector2(220,655)
	use_button.size = Vector2(260,36)
	walk_hint = label_at("WASD / OKLAR · YÜRÜ    E · YAKINDAKİ EŞYAYI KULLAN",Rect2(505,662,730,24),12,SKIN.MUTED)
	edit_tools = HBoxContainer.new()
	edit_tools.position = Vector2(220,655)
	edit_tools.size = Vector2(1020,36)
	edit_tools.add_theme_constant_override("separation",12)
	add_child(edit_tools)
	furniture_option = OptionButton.new()
	furniture_option.custom_minimum_size = Vector2(190,36)
	furniture_option.focus_mode = Control.FOCUS_NONE
	for title in NAMES: furniture_option.add_item(title)
	SKIN.button(furniture_option)
	edit_tools.add_child(furniture_option)
	button(edit_tools,"EKLE · 3 ALTIN",func(): home_action.emit("add_furniture",{"type":furniture_option.selected}))
	button(edit_tools,"R · DÖNDÜR",_rotate_selected)
	button(edit_tools,"KALDIR",_remove_selected)
	edit_tools.visible = false

func _default_items() -> Array[Dictionary]:
	return [
		{"type":0,"x":300.0,"y":260.0,"rotation":0},
		{"type":1,"x":540.0,"y":398.0,"rotation":0},
		{"type":3,"x":670.0,"y":360.0,"rotation":0},
		{"type":4,"x":920.0,"y":235.0,"rotation":0},
		{"type":5,"x":995.0,"y":490.0,"rotation":0},
		{"type":6,"x":820.0,"y":239.0,"rotation":0},
		{"type":7,"x":625.0,"y":460.0,"rotation":0},
		{"type":8,"x":1040.0,"y":270.0,"rotation":0}
	]

func configure(items: Array, start_furnished: bool = true) -> void:
	if material_lighting!=null:
		material_lighting.signature = ""
		material_lighting.layout_wait = 0.0
	founder_animation.reset()
	guest_routes.clear()
	guest_nav_grid = null
	guest_nav_signature = ""
	guest_frame.clear()
	imported_room_id = ""
	if life != null and building_title != null:
		building_title.text = str(life.housing.TYPES.get(building_kind(),{}).get("name","Ev")).to_upper()
		building_address.text = str(life.state.data.region_id).to_upper()+" / "+str(life.state.data.properties.get(life.home_id,{}).get("name",""))
	guest_positions.clear()
	guest_animations.clear()
	guest_sitting.clear()
	guest_seat_visuals.clear()
	actor_visual = ENTRY
	furniture.clear()
	if items.is_empty() and start_furnished:
		furniture = _default_items()
	else:
		for raw in items:
			if raw is Dictionary:
				var item: Dictionary = raw.duplicate(true)
				item.type = clampi(int(item.get("type",0)),0,NAMES.size()-1)
				if item.has("studio_id"):
					item.x = clampf(float(item.get("x",400)),120.0,1160.0)
					item.y = clampf(float(item.get("y",300)),55.0,620.0)
				else:
					item.x = clampf(float(item.get("x",400)),ROOM.position.x+28,ROOM.end.x-28)
					item.y = clampf(float(item.get("y",300)),ROOM.position.y+28,ROOM.end.y-28)
				item.rotation = posmod(int(item.get("rotation",0)),4)
				furniture.append(item)
	selected = -1
	dragging = false
	editing = false
	seated = false
	chest_open = false
	opened_chest = -1
	actor_position = ENTRY
	FLOORPLANS.restore(self)
	var entrance: Array = FLOORPLANS.floor_data(self).get("entry",[640,565])
	ENTRY = Vector2(entrance[0],entrance[1])
	actor_position = ENTRY
	actor_visual = ENTRY
	IMPORTED.clear_surfaces(self)
	imported_room_id = ""
	if FLOORPLANS.active(self) and building_title!=null:
		var preset_id: String = str(life.state.data.properties.get(life.home_id,{}).get("ready_preset",floorplan_id))
		var preset: Dictionary = preload("res://scripts/life/ReadyBuildings.gd").catalog().get(preset_id,{})
		building_title.text = str(preset.get("name",FLOORPLANS.catalog().get(floorplan_id,{}).get("name",floorplan_id))).to_upper()
	if life!=null:
		life.interiors.apply(self)
		if FLOORPLANS.active(self): FLOORPLANS.capture(self)
	if not FLOORPLANS.active(self) and not studio_authored(): _migrate_pantry()
	if life!=null and current_floor==0: life.personal_prayer.ensure_public_mats(self)
	seats.reset(self)
	LAMPS.prepare(self)
	_ensure_free_position()
	_sync_edit_controls()
	_set_status("Evine hoş geldin. WASD ile yürü; eşyaya yaklaş ve E'ye bas.")
	refresh_routes()
	queue_redraw()

func snapshot() -> Array:
	FLOORPLANS.capture(self)
	return furniture.duplicate(true)

func _migrate_pantry() -> void:
	if life==null: return
	var property: Dictionary = life.state.data.properties.get(life.home_id,{})
	if property.is_empty() or property.get("pantry_migrated",false): return
	for item in furniture:
		if int(item.type)==8:
			property.pantry_migrated = true
			return
	if add_piece(8): property.pantry_migrated = true

func set_fire_lit(value: bool) -> void:
	fire_lit = value
	queue_redraw()

func add_piece(kind: int) -> bool:
	if not can_edit(): return false
	var item: Dictionary = {"type":clampi(kind,0,NAMES.size()-1),"x":600.0,"y":300.0,"rotation":0}
	furniture.append(item)
	var index: int = furniture.size()-1
	for row in range(5):
		for column in range(8):
			item.x = 260.0+column*110.0
			item.y = 220.0+row*75.0
			if _valid_placement(index):
				seats.reset(self)
				selected = index
				_set_status(NAMES[int(item.type)]+" eklendi. Düzenleme modunda taşıyabilirsin.")
				home_action.emit("layout",{"items":snapshot()})
				queue_redraw()
				return true
	furniture.remove_at(index)
	_set_status("Bu eşya için boş yer yok; önce yer aç.")
	return false

func _item_size(kind: int) -> Vector2:
	return [Vector2(116,76),Vector2(105,64),Vector2(40,38),Vector2(88,64),Vector2(95,62),Vector2(70,50),Vector2(100,38),Vector2(170,105),Vector2(60,74),Vector2(44,36)][clampi(kind,0,9)]

func _item_rect(item: Dictionary) -> Rect2:
	if item.has("studio_id") and life!=null: return life.interiors.rect(item)
	var dimensions: Vector2 = _item_size(int(item.type))
	if int(item.get("rotation",0))%2 != 0: dimensions = Vector2(dimensions.y,dimensions.x)
	return Rect2(Vector2(float(item.x),float(item.y))-dimensions*0.5,dimensions)

func interior_room_key() -> String:
	return str(life.home_id)+(".floor_%d" % current_floor if current_floor>0 else "") if life!=null else ""

func walkable(point: Vector2) -> bool:
	var allowed: Array = FLOORPLANS.floor_data(self).get("walk_areas",[])
	if not allowed.is_empty():
		var inside := false
		for raw in allowed:
			if FLOORPLANS.area(raw).has_point(point): inside = true; break
		if not inside: return false
	if life!=null and life.interiors.stroke_blocked(interior_room_key(),point): return false
	if not Rect2(ROOM.position+Vector2(15,66),ROOM.size-Vector2(30,78)).has_point(point): return false
	for wall in interior_walls():
		if wall.grow(10).has_point(point): return false
	for item in furniture:
		if item.has("studio_id"):
			# Rugs and suspended/wall-mounted ornaments never block walking.
			if life!=null and INTERIOR_LAYERS.render_layer(item) in ["floor","wall","ceiling"]: continue
			if not item.get("solid",false): continue
		if int(item.type) != 7 and _item_rect(item).grow(10).has_point(point): return false
		if item.has("studio_id") and item.get("solid",false) and _item_rect(item).grow(10).has_point(point): return false
	return true

func studio_authored() -> bool:
	return life!=null and life.interiors.rooms.has(str(life.home_id)) and not FLOORPLANS.active(self)

func interior_walls() -> Array[Rect2]:
	if studio_authored(): return []
	return FLOORPLANS.obstacles(self) if FLOORPLANS.active(self) else BUILDINGS.walls(building_kind())

func building_kind() -> String:
	if life == null: return "house"
	return str(life.state.data.properties.get(life.home_id,{}).get("building_kind","house"))

func guest_route(origin: Vector2, destination: Vector2, actor_id: String = "") -> PackedVector2Array:
	return BUILDINGS.route(self,origin,destination,actor_id)

func _ensure_free_position() -> void:
	# Getting up from a seat must not place the player into a seated NPC.
	if actor_clear(actor_position): return
	for radius in [30,45,60,90]:
		for direction in [Vector2.DOWN,Vector2.RIGHT,Vector2.LEFT,Vector2.UP]:
			var nearby: Vector2 = actor_position+direction*radius
			if actor_clear(nearby):
				actor_position = nearby
				return
	for row in range(10):
		for column in range(20):
			var point: Vector2 = Vector2(200+column*44,590-row*40)
			if actor_clear(point):
				actor_position = point
				return

func guest_foot(guest: Dictionary) -> Vector2:
	var key: String = str(guest.get("id",-1))
	var standing: Vector2 = guest_positions.get(key,ENTRY)
	if float(guest_sitting.get(key,0.0))>0.8 and guest_seat_visuals.has(key):
		return guest_seat_visuals[key]
	return standing

func actor_clear(point: Vector2) -> bool:
	if not walkable(point): return false
	for guest in guest_frame:
		var key: String = str(guest.get("id",-1))
		if not guest_positions.has(key): continue
		if point.distance_to(guest_foot(guest))<PLAYER_BODY_RADIUS+GUEST_BODY_RADIUS and point.distance_to(guest_foot(guest))<=actor_position.distance_to(guest_foot(guest))+0.01:
			return false
	return true

func guest_step_clear(identifier: String, point: Vector2) -> bool:
	if not walkable(point): return false
	var previous: Vector2 = guest_positions.get(identifier,point)
	var limit: float = PLAYER_BODY_RADIUS+GUEST_BODY_RADIUS
	# Actors already overlapping (e.g. loading a save at the doorway)
	# must be able to move APART; never hard-freeze them inside each other.
	if point.distance_to(actor_position)<limit and point.distance_to(actor_position)<=previous.distance_to(actor_position)+0.01: return false
	for guest in guest_frame:
		var key: String = str(guest.get("id",-1))
		if key==identifier or not guest_positions.has(key): continue
		var other: Vector2 = guest_foot(guest)
		if point.distance_to(other)<GUEST_BODY_RADIUS*2.0 and point.distance_to(other)<=previous.distance_to(other)+0.01: return false
	return true

func move_actor(direction: Vector2, delta: float) -> void:
	if life!=null and life.conversation_panel!=null and life.conversation_panel.visible: return
	if editing or direction.length_squared() < 0.01: return
	if founder_animation.locked(): return
	if seated:
		founder_animation.stand()
		if not founder_animation.sitting:
			seated = false
			seats.release_player()
			_ensure_free_position()
			actor_visual = actor_position
		return
	var pace: float = preload("res://scripts/visual/CharacterGait.gd").pace("walk",direction,(96.0/128.0)*INTERIOR_ACTOR_SCALE/0.65)
	var motion: Vector2 = direction.normalized()*minf(67.5,pace)*preload("res://scripts/visual/CharacterGait.gd").multiplier()*clampf(delta,0,1)
	var steps: int = maxi(1,int(ceil(motion.length()/5.0)))
	var increment: Vector2 = motion/steps
	for step in range(steps):
		var horizontal := actor_position+Vector2(increment.x,0)
		if actor_clear(horizontal): actor_position = horizontal
		var vertical := actor_position+Vector2(0,increment.y)
		if actor_clear(vertical): actor_position = vertical
	actor_visual = actor_position
	animation_time += delta
	animation_frame = int(animation_time/0.13)%4
	queue_redraw()

func item_distance(item: Dictionary) -> float:
	var point: Dictionary=preload("res://scripts/life/StudioWorkpoints.gd").find(self,"interact",str(item.get("studio_id",item.get("id",""))))
	if not point.is_empty(): return actor_position.distance_to(Vector2(point.x,point.y))
	var area := _item_rect(item)
	var closest := Vector2(clampf(actor_position.x,area.position.x,area.end.x),clampf(actor_position.y,area.position.y,area.end.y))
	return actor_position.distance_to(closest)

func is_writing_desk(item: Dictionary) -> bool:
	return int(item.type) == 3 and not item.has("studio_id")

func nearest_item() -> int:
	var nearest: int = -1
	var distance: float = 52.0
	for index in range(furniture.size()):
		var current: float = item_distance(furniture[index])
		if current < distance and (int(furniture[index].type) != 7 or bool(furniture[index].get("seatable",false)) or LAMPS.can_toggle(furniture[index]) or furniture[index].get("behavior","")=="light_switch"):
			distance = current
			nearest = index
	return nearest

func _founder_reading() -> bool:
	if life==null or not life.panel.visible or life.panel.page!="reader": return false
	var copy: Dictionary=life.library.data().copies.get(str(life.panel.context.get("copy","")),{})
	return not copy.is_empty() and copy.get("room","")=="bag"

var entry_cooldown := 0.0
func _process(delta: float) -> void:
	entry_cooldown=maxf(0,entry_cooldown-delta)
	if not visible: return
	effect_time = fposmod(effect_time+delta,3600)
	if life != null:
		var guests: Array = life.gatherings.guests() if current_floor==0 else []
		guest_frame = guests
		requesting_floor=life.conversation.waiting()
		var present: Array = []
		for guest in guests: present.append(str(guest.id))
		for key in guest_positions.keys():
			if key not in present:
				guest_positions.erase(key)
				guest_sitting.erase(key)
				guest_seat_visuals.erase(key)
				guest_routes.clear()
		for guest in guests:
			var key := str(guest.id)
			var dance_demo=life.game.get_node_or_null("LodgeDanceDemo")
			if dance_demo!=null and dance_demo.animate_guest(self,guest,delta): continue
			var initial: Vector2 = Vector2(float(guest.get("from_x",ENTRY.x)),float(guest.get("from_y",ENTRY.y))) if guest.get("leaving_worship",false) else ENTRY
			# Admit one body at a time; unspawned guests wait outside the door.
			if not guest_positions.has(key):
				if not guest.get("leaving_worship",false) and (entry_cooldown>0 or not life.conversation.data().departures.is_empty()): continue
				if guest_positions.values().any(func(at): return at.distance_to(initial)<GUEST_BODY_RADIUS*2.0+8): continue
				entry_cooldown=0.8
				guest_positions[key]=initial
				guest_sitting[key]=0.0
			var current: Vector2 = guest_positions[key]
			current = seats.free_origin(current)
			var target := Vector2(guest.x,guest.y)
			var path_key := key+":"+str(target)
			if current.distance_to(target)<4: guest_routes[path_key] = PackedVector2Array()
			elif not guest_routes.has(path_key): guest_routes[path_key] = guest_route(current,target,key)
			var route: PackedVector2Array = guest_routes[path_key]
			while not route.is_empty() and current.distance_to(route[0])<4: route.remove_at(0)
			guest_routes[path_key] = route
			var next: Vector2 = route[0] if not route.is_empty() else target
			if route.is_empty() and current.distance_to(target)>25:
				guest_routes.erase(path_key)
				continue
			# Move towards the next waypoint in bounded small steps to prevent
			# tunneling through the player or another guest at low frame rates.
			var guest_person = life.requests.npc(int(guest.id))
			var guest_speed := 55.0
			if guest_person!=null and not preload("res://scripts/visual/SharedCharacterAnimation.gd").actor_for(guest_person.data).is_empty():
				var walk_clip: String = preload("res://scripts/visual/SharedCharacterAnimation.gd").choose(guest_person.data,true,false)
				guest_speed = preload("res://scripts/visual/CharacterGait.gd").pace(walk_clip,next-current,INTERIOR_ACTOR_SCALE)
			var intended: Vector2 = current.move_toward(next,guest_speed*preload("res://scripts/visual/CharacterGait.gd").multiplier()*minf(delta,0.1))
			var moved: Vector2 = current
			var segments: int = maxi(1,int(ceilf(current.distance_to(intended)/5.0)))
			for segment in range(segments):
				var step_at: Vector2 = moved.move_toward(intended,5.0)
				if not guest_step_clear(key,step_at):
					guest_routes.erase(path_key)
					var direction := (next-moved).normalized()
					var avoided := false
					for angle in [PI/4,-PI/4,PI/2,-PI/2]:
						var alternative := moved+direction.rotated(angle)*5.0
						if guest_step_clear(key,alternative): step_at=alternative; avoided=true; break
					if not avoided: break
				moved = step_at
			guest_positions[key] = moved
			var movement: Vector2 = guest_positions[key]-current
			guest_facing[key] = preload("res://scripts/visual/FounderAnimation.gd").direction(movement,int(guest_facing.get(key,0)))
			guest_frames[key] = int(effect_time/0.13)%4 if movement.length()>0.1 else 0
			if guest.get("standing",false) and guest_positions[key].distance_to(target)<5: guest_facing[key]=int(guest.get("facing",3))
			var arrived: bool = guest.get("seated",false) and guest_positions[key].distance_to(target)<5
			if arrived and guest.has("seat_id"): life.lodge.habits.remember_seat(int(guest.id),str(guest.seat_id))
			if arrived and guest.has("draw_x"): guest_seat_visuals[key] = Vector2(guest.draw_x,guest.draw_y)
			guest_sitting[key] = move_toward(float(guest_sitting.get(key,0)),1.0 if arrived else 0.0,delta*3)
			var person = life.requests.npc(int(guest.id))
			if person!=null and not preload("res://scripts/visual/SharedCharacterAnimation.gd").actor_for(person.data).is_empty():
				if not guest_animations.has(key): guest_animations[key]=preload("res://scripts/visual/SharedCharacterAnimation.gd").new()
				var anim = guest_animations[key]
				anim.actor=anim.actor_for(person.data)
				anim.requested_action=str(guest.get("studio_action",""))
				var floor_pose: bool = guest.get("floor_seat",false)
				anim.update(person.data,delta,movement/INTERIOR_ACTOR_SCALE,person.bubble_timer>0,arrived,floor_pose,bool(life.conversation.data().active) and str(life.conversation.data().venue)==life.home_id and guest_positions[key].distance_to(target)<5 and not guest.get("leaving_worship",false))
				if guest.has("studio_facing") and guest_positions[key].distance_to(target)<12: anim.facing=int(guest.studio_facing)
				if arrived or (guest.get("standing",false) and guest_positions[key].distance_to(target)<5): anim.facing=int(guest.get("facing",0))
			if guest.get("leaving_worship",false) and guest_positions[key].distance_to(ENTRY)<12.0:
				life.gatherings.complete_worship_exit(int(guest.id))
	var visual_target: Vector2 = actor_position
	if seated and seats.available().has(seats.player_seat):
		var seat: Dictionary = seats.available()[seats.player_seat]
		visual_target = Vector2(float(seat.get("draw_x",seat.x)),float(seat.get("draw_y",seat.y)))
	actor_visual = visual_target
	feedback_seconds = maxf(0,feedback_seconds-delta)
	var direction := Vector2(float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	var modal_open: bool = life != null and (life.quick.visible or life.panel.visible)
	var previous_position: Vector2 = actor_position
	if direction != Vector2.ZERO and not modal_open: move_actor(direction,delta)
	else: animation_frame = 0
	var displacement: Vector2 = actor_position-previous_position
	if not seated and displacement.length()>0.001: facing = founder_animation.direction(displacement,facing)
	if seated and not founder_animation.sitting: founder_animation.sit(_founder_floor_seat())
	if displacement.length()<0.001 and _founder_reading():
		founder_animation.step(delta,false,false,true)
	elif displacement.length()<0.001 and life!=null and (life.conversation.player_speaking() or life.game.player.speech_remaining>0):
		founder_animation.step(delta,false,true)
	else:
		founder_animation.travel(delta,displacement,29.59*(96.0/128.0)*INTERIOR_ACTOR_SCALE/0.65)
	if seated and not founder_animation.sitting:
		seated = false
		seats.release_player()
		_ensure_free_position()
	if not editing:
		selected = nearest_item()
		use_button.text = "E · AYAĞA KALK" if seated else ("E · EVDEN ÇIK" if actor_position.distance_to(ENTRY) < 30 else ("E · "+("OTUR" if furniture[selected].get("seatable",false) else VERBS[int(furniture[selected].type)]) if selected >= 0 else "E · EŞYAYA YAKLAŞ"))
		use_button.disabled = not seated and actor_position.distance_to(ENTRY) >= 30 and selected < 0
		if not seated and selected>=0 and LAMPS.can_toggle(furniture[selected]):
			use_button.text = "E · LAMBAYI SÖNDÜR" if furniture[selected].get("lamp_on",true) else "E · LAMBAYI YAK"
		if not seated and selected>=0 and furniture[selected].get("behavior","")=="light_switch":
			use_button.text = "E · IŞIKLARI AÇ / KAPAT"
		if feedback_seconds <= 0:
			status.text = NAMES[int(furniture[selected].type)]+" · "+("Otur" if furniture[selected].get("seatable",false) else VERBS[int(furniture[selected].type)]) if selected >= 0 else "WASD ile yürü · F ile eşya düzenle · Kapıda E ile çık"
		if life != null:
			for guest in guest_frame:
				if life.requests.nearby(life.requests.npc(int(guest.id))):
					use_button.text = "E · SOHBET ET"
					use_button.disabled = false
					break
	if editing and not route_warning.is_empty():
		status.text = route_warning
		status.modulate = Color("ff7777")
	else: status.modulate = Color.WHITE
	if Engine.get_frames_per_second()<22 and Time.get_ticks_msec()>=next_low_fps_log_ms:
		next_low_fps_log_ms = Time.get_ticks_msec()+5000
		print("INTERIOR PERF: fps=",Engine.get_frames_per_second()," guests=",guest_frame.size()," furniture=",furniture.size()," nav_cached=",guest_nav_grid!=null)
	queue_redraw()

func refresh_routes() -> void:
	var result: Dictionary = preload("res://scripts/life/InteriorRoutes.gd").check(self)
	route_warning = "GİRİŞ KAPALI · Kapının önünü boşalt." if result.entry_blocked else ("%d eşyaya kapıdan ulaşılamıyor." % result.blocked.size() if not result.blocked.is_empty() else "")

func interact() -> void:
	if editing: return
	if not seated and FLOORPLANS.interact(self): return
	if life!=null and life.visual_props.pickup(): return
	if life != null:
		for guest in guest_frame:
			var person = life.requests.npc(int(guest.id))
			if life.requests.nearby(person):
				life.quick.person(int(guest.id))
				return
	if seated:
		founder_animation.stand()
		if not founder_animation.sitting:
			seated = false
			seats.release_player()
			_ensure_free_position()
		actor_visual = actor_position
		_set_status("Ayağa kalktın.")
		return
	if current_floor==0 and actor_position.distance_to(ENTRY) < 30:
		home_action.emit("exit",{})
		return
	selected = nearest_item()
	if selected < 0:
		_set_status("Önce kullanmak istediğin eşyaya yaklaş.")
		return
	var interaction: Dictionary=preload("res://scripts/life/StudioWorkpoints.gd").find(self,"interact",str(furniture[selected].get("studio_id",furniture[selected].get("id",""))))
	if not interaction.is_empty(): facing=int(interaction.facing)
	var kind := int(furniture[selected].type)
	if furniture[selected].get("behavior","")=="light_switch":
		preload("res://scripts/life/AreaLightSwitch.gd").toggle(self,furniture[selected])
		return
	if LAMPS.can_toggle(furniture[selected]):
		var enabled: bool = not bool(furniture[selected].get("lamp_on",true))
		LAMPS.set_enabled(self,furniture[selected],enabled)
		_set_status("Lambayı yaktın." if enabled else "Lambayı söndürdün.")
		return
	if life!=null and life.interiors.interact(furniture[selected]): return
	if furniture[selected].get("seatable",false):
		if not seats.claim_player(selected):
			_set_status("Bu minder / halı oturma noktası dolu veya erişilemiyor.")
			return
		var sit_spot: Dictionary = seats.available()[seats.player_seat]
		seated = true
		founder_animation.sit(_founder_floor_seat())
		actor_position = Vector2(float(sit_spot.x),float(sit_spot.y))
		facing = int(sit_spot.get("facing",0))
		actor_visual = Vector2(float(sit_spot.get("draw_x",sit_spot.x)),float(sit_spot.get("draw_y",sit_spot.y)))
		home_action.emit("sit",{})
		queue_redraw()
		return
	match kind:
		0: home_action.emit("sleep",{})
		1,2,9:
			if not seats.claim_player(selected):
				_set_status("Bu oturma yeri dolu veya erişilemiyor.")
				return
			seated = true
			founder_animation.sit(_founder_floor_seat())
			actor_position = _item_rect(furniture[selected]).get_center()+Vector2(0,15)
			facing = int(seats.available()[seats.player_seat].get("facing",0))
			var spot: Dictionary = seats.available()[seats.player_seat]
			actor_visual = Vector2(float(spot.get("draw_x",spot.x)),float(spot.get("draw_y",spot.y)))
			home_action.emit("sit",{})
		3: home_action.emit("desk",{})
		4:
			if life!=null: life.quick.stove()
			else: home_action.emit("fire",{})
		5:
			chest_open = not chest_open if opened_chest == selected else true
			opened_chest = selected
			home_action.emit("chest",{})
		6:
			if life!=null: life.library.open_shelf(furniture[selected])
			else: home_action.emit("bookshelf",{})
		8:
			if life != null: life.open("inventory",{"food_only":true})
		_: home_action.emit("rest",{})
	queue_redraw()

func _use_selected() -> void:
	interact()

func _set_status(message: String) -> void:
	if status != null: status.text = message
	feedback_seconds = 6.0

func can_edit() -> bool:
	return life!=null and life.properties.can_edit(str(life.home_id))

func deny_edit() -> void:
	editing = false
	dragging = false
	_sync_edit_controls()
	_set_status("Burayı düzenleme yetkin yok. Yalnızca kendi mülkünü veya sana tahsis edilen dergâhı düzenleyebilirsin.")

func toggle_edit() -> void:
	if not can_edit():
		deny_edit()
		return
	if dragging: _finish_drag()
	editing = not editing
	seated = false
	seats.release_player()
	_ensure_free_position()
	_sync_edit_controls()
	_set_status("Eşyayı seçip sürükle. Kapıyı açık bırak; F ile yürümeye dön." if editing else "Yürüme modu · Eşyaya yaklaş ve E'ye bas.")
	queue_redraw()

func _sync_edit_controls() -> void:
	var allowed := can_edit()
	if not allowed: editing = false
	edit_button.disabled = not allowed
	edit_button.tooltip_text = "Yalnızca kendi mülkün veya sana tahsis edilen dergâh düzenlenebilir." if not allowed else "Eşyaları düzenle"
	edit_tools.visible = editing
	use_button.visible = not editing
	walk_hint.visible = not editing
	edit_button.text = "F · YÜRÜMEYE DÖN" if editing else "F · DÜZENLE"

func _valid_placement(index: int) -> bool:
	var area := _item_rect(furniture[index])
	var bounds := Rect2(ROOM.position+Vector2(8,60),ROOM.size-Vector2(16,68))
	if not bounds.encloses(area) or area.intersects(Rect2(570,535,140,80)): return false
	if int(furniture[index].type) == 7: return true
	for wall in interior_walls():
		if area.grow(2).intersects(wall): return false
	if building_kind() != "house" and not FLOORPLANS.active(self) and area.intersects(Rect2(600,260,80,355)): return false
	for other in range(furniture.size()):
		if other == index or int(furniture[other].type)==7: continue
		if furniture[other].has("studio_id") and (not furniture[other].get("solid",false) or INTERIOR_LAYERS.render_layer(furniture[other])!="object"): continue
		if area.grow(3).intersects(_item_rect(furniture[other])): return false
	return true

func _finish_drag() -> void:
	if not can_edit():
		if selected>=0 and selected<furniture.size() and not drag_original.is_empty(): furniture[selected] = drag_original.duplicate(true)
		deny_edit()
		return
	if selected >= 0 and selected < furniture.size():
		if not _valid_placement(selected):
			furniture[selected] = drag_original.duplicate(true)
			_set_status("Buraya yerleşmiyor: duvarı, kapıyı veya başka eşyayı kapatıyor.")
		else:
			guest_routes.clear()
			home_action.emit("layout",{"items":snapshot()})
	dragging = false

func _gui_input(event: InputEvent) -> void:
	if not editing and not seated and event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		if FLOORPLANS.click_stair(self,event.position):
			accept_event()
			return
	if not editing or not can_edit(): return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			selected = -1
			var hits: Array[int] = []
			for index in range(furniture.size()):
				if int(furniture[index].type) == 7: hits.append(index)
			hits.append_array(_solid_order())
			hits.reverse()
			for index in hits:
				if _item_rect(furniture[index]).has_point(event.position):
					selected = index
					drag_original = furniture[index].duplicate(true)
					drag_delta = Vector2(furniture[index].x,furniture[index].y)-event.position
					dragging = true
					break
		elif dragging: _finish_drag()
		queue_redraw()
		accept_event()
	elif event is InputEventMouseMotion and dragging and selected >= 0:
		furniture[selected].x = event.position.x+drag_delta.x
		furniture[selected].y = event.position.y+drag_delta.y
		queue_redraw()
		accept_event()

func _input(event: InputEvent) -> void:
	if visible and life!=null and life.broadcast_equipment.input(event):
		get_viewport().set_input_as_handled()
		return
	if not visible or not event is InputEventKey or not event.pressed or event.echo: return
	if life != null and (life.quick.visible or life.panel.visible or (life.conversation_panel!=null and life.conversation_panel.visible)): return
	match event.keycode:
		KEY_ESCAPE:
			if editing: toggle_edit()
			else: home_action.emit("exit",{})
		KEY_E: interact()
		KEY_F: toggle_edit()
		KEY_R:
			if editing: _rotate_selected()
		_: return
	get_viewport().set_input_as_handled()

func _rotate_selected() -> void:
	if not can_edit() or not editing or selected < 0 or selected >= furniture.size(): return
	var previous: int = int(furniture[selected].rotation)
	furniture[selected].rotation = posmod(previous+1,4)
	if not _valid_placement(selected):
		furniture[selected].rotation = previous
		_set_status("Döndürmek için yeterli boşluk yok.")
	else: home_action.emit("layout",{"items":snapshot()})
	queue_redraw()

func _remove_selected() -> void:
	if not can_edit() or not editing or selected < 0 or selected >= furniture.size(): return
	if life!=null and int(furniture[selected].type)==6 and life.library.shelf_count(life.home_id,life.library.shelf_id(furniture[selected]))>0:
		_set_status("Önce kitaplıktaki nüshaları al.")
		return
	furniture.remove_at(selected)
	selected = -1
	chest_open = false
	opened_chest = -1
	home_action.emit("layout",{"items":snapshot()})
	queue_redraw()

const INTERIOR_ACTOR_SCALE := 1.4

func seated_depth(at: Vector2, sitting: bool) -> float:
	var depth := at.y
	if sitting:
		for item in furniture:
			if int(item.type) not in [1,2,9]: continue
			var area := _item_rect(item)
			if area.grow(12).has_point(at): depth = maxf(depth,area.end.y+1)
	return depth

func _founder_floor_seat() -> bool:
	if selected<0 or selected>=furniture.size(): return false
	var item: Dictionary = furniture[selected]
	return int(item.get("type",-1)) in [7,9] or str(item.get("layer",""))=="floor" or "cushion" in str(item.get("asset","")) or "prayer_mat" in str(item.get("asset",""))

func _prayer_venue() -> bool:
	return building_kind() in ["mescit","mosque","worship","chapel"] or (life!=null and life.worship.data().venues.get(life.state.data.region_id,"")==life.home_id)

func _founder_praying() -> bool:
	if life==null: return false
	return not life.personal_prayer.data().active.is_empty() or (life.player_action!=null and life.player_action.action in ["prayer","worship"]) or (seated and founder_animation.floor_seat and _prayer_venue())

func _guest_praying(guest: Dictionary, position: Vector2) -> bool:
	if guest.get("leaving_worship",false) or position.distance_to(Vector2(float(guest.x),float(guest.y)))>=5.0: return false
	return str(guest.get("action","")) in ["prayer","worship"] or guest.get("worship_seated",false) or (guest.get("seated",false) and guest.get("floor_seat",false) and _prayer_venue())

func _draw_actor() -> void:
	draw_rect(Rect2(actor_position-Vector2(15,3),Vector2(30,8)),Color("161c2155"))
	var praying: bool = _founder_praying()
	if praying:
		facing = 3
		preload("res://scripts/life/ActionVisual.gd").paint_prayer(self,actor_visual,CHARACTER.PLAYER_PROFILE,0,Time.get_ticks_msec()/1000.0,INTERIOR_ACTOR_SCALE)
	else:
		draw_set_transform(actor_visual,0,Vector2.ONE*INTERIOR_ACTOR_SCALE)
		founder_animation.paint(self,Vector2.ZERO,facing)
		draw_set_transform(Vector2.ZERO)
	if life!=null and life.career.rewards.equipped() and not praying:
		draw_set_transform(actor_visual,0,Vector2.ONE*INTERIOR_ACTOR_SCALE)
		preload("res://scripts/V07Wardrobe.gd").paint(self,Vector2.ZERO,1)
		draw_set_transform(Vector2.ZERO)

func _solid_order() -> Array[int]:
	var ordered: Array[int] = []
	for index in range(furniture.size()):
		if (furniture[index].has("studio_id") and life!=null and INTERIOR_LAYERS.render_layer(furniture[index])=="object") or (not furniture[index].has("studio_id") and int(furniture[index].type)!=7): ordered.append(index)
	ordered.sort_custom(func(first,second):
		if float(furniture[first].get("z",0))!=float(furniture[second].get("z",0)): return float(furniture[first].get("z",0))<float(furniture[second].get("z",0))
		return _item_rect(furniture[first]).end.y < _item_rect(furniture[second]).end.y)
	return ordered

# The visual foot is what the viewer sees while a guest settles into a
# chair; depth ordering must use that location, not an old route waypoint.
func guest_render_point(guest: Dictionary) -> Vector2:
	var key: String = str(guest.get("id",-1))
	var standing: Vector2 = guest_positions.get(key,ENTRY)
	return standing.lerp(guest_seat_visuals.get(key,standing),float(guest_sitting.get(key,0.0)))

func _draw_guest(guest: Dictionary) -> void:
	if preload("res://scripts/life/TestTargetOverlay.gd").enabled and guest_positions.has(str(guest.id)):
		draw_line(guest_positions[str(guest.id)],Vector2(guest.x,guest.y),Color(0.3,1,0.7,0.7),2)
	if not guest_positions.has(str(guest.id)): return
	var key: String = str(guest.get("id",-1))
	var standing: Vector2 = guest_positions.get(key,ENTRY)
	var seated_guest: bool = guest.get("seated",false) and standing.distance_to(Vector2(float(guest.x),float(guest.y)))<5.0
	var sitting_blend: float = float(guest_sitting.get(key,0.0))
	var at: Vector2 = guest_render_point(guest)
	if get_local_mouse_position().distance_to(at+Vector2(0,-35))<36:
		draw_string(ThemeDB.fallback_font,at+Vector2(-50,-100),life.lodge.intent(int(guest.id),guest),HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("ffe3a0"))
	var person = life.requests.npc(int(guest.id))
	var profile: Dictionary = person.data if person!=null else {}
	var look: int = int(guest.get("facing",0)) if seated_guest else int(guest_facing.get(key,0))
	# Legacy villagers have four sprite directions; retain the requested seat
	# direction in data and use its vertical component until diagonal art exists.
	if look>=4 and not guest_animations.has(key): look = 0 if look in [4,5] else 3
	var praying: bool = _guest_praying(guest,standing)
	if praying:
		look = 3
		preload("res://scripts/life/ActionVisual.gd").paint_prayer(self,at,profile,int(guest.id),Time.get_ticks_msec()/1000.0,INTERIOR_ACTOR_SCALE)
	else:
		draw_set_transform(at,0,Vector2.ONE*INTERIOR_ACTOR_SCALE)
		if guest_animations.has(key): guest_animations[key].paint(self,Vector2.ZERO)
		else: CHARACTER.paint(self,Vector2.ZERO,profile,int(guest.id),look,int(guest_frames.get(key,0)),sitting_blend)
		draw_set_transform(Vector2.ZERO)
	if int(guest.id) in requesting_floor and standing.distance_to(Vector2(guest.x,guest.y))<12:
		# A small raised-hand request marker, distinct from a speaking animation.
		var hand=at+Vector2(22,-82+sin(effect_time*2.0+float(guest.id))*2.0)
		draw_circle(hand,10,Color("19252be8"))
		draw_line(hand+Vector2(-2,5),hand+Vector2(-2,-1),Color("edcb81"),4)
		for finger in range(4): draw_line(hand+Vector2(-5+finger*2,-1),hand+Vector2(-5+finger*2,-6+abs(finger-1)),Color("edcb81"),1.5)
		draw_line(hand+Vector2(-4,2),hand+Vector2(-7,-1),Color("edcb81"),2)
	preload("res://scripts/visual/LodgeTeaProps.gd").draw_worker(self,int(guest.id),at)
	if not praying and profile.has("uniform") and profile.get("uniform_mode","")!="hidden" and (profile.get("uniform_mode","daily")=="daily" or profile.has("gathering_venue")):
		draw_set_transform(at,0,Vector2.ONE*INTERIOR_ACTOR_SCALE)
		preload("res://scripts/life/UniformVisual.gd").paint(self,Vector2(0,7*sitting_blend),profile.uniform,look,0,int(profile.get("age",30))<16)
		draw_set_transform(Vector2.ZERO)
	if not guest_animations.has(key) and guest.get("action","")!="" and standing.distance_to(Vector2(float(guest.x),float(guest.y)))<5.0:
		preload("res://scripts/life/ActionVisual.gd").paint(self,at,str(guest.action),Time.get_ticks_msec()/1000.0,look)

func _draw() -> void:
	draw_rect(Rect2(18,12,1244,54),Color("1b2025"))
	draw_rect(Rect2(18,640,1244,64),Color("1b2025"))
	draw_line(Vector2(18,64),Vector2(1262,64),Color("8a7046"),1)
	draw_line(Vector2(18,640),Vector2(1262,640),Color("8a7046"),1)
	var room_texture: Texture2D = life.visuals.texture_for("room."+building_kind()) if life!=null else null
	if room_texture==null and life!=null: room_texture = life.visuals.texture_for("room.house")
	var authored_plan: bool = FLOORPLANS.floor_data(self).has("presentation")
	if authored_plan: room_texture = IMPORTED.texture({"path":FLOORPLANS.floor_data(self).presentation.backplate})
	if studio_authored() and not authored_plan: room_texture = IMPORTED.texture({"path":"res://assets/packs/lodge-demo/room.png"})
	var material_room := str(life.home_id) if life!=null else ""
	if life!=null: preload("res://scripts/life/ReadyBuildings.gd").select_room(material_room,life.state.data.properties.get(material_room,{}))
	if authored_plan or imported_room_id!=material_room or imported_generation!=IMPORTED.generation:
		IMPORTED.clear_surfaces(self)
		imported_room_id = material_room
		imported_generation = IMPORTED.generation
	if material_backplate!=null:
		if life!=null: material_backplate.configure_environment(FLOORPLANS.floor_data(self).get("presentation",{}),FLOORPLANS.daylight(float(life.game.minute)),float(life.game.climate.rain),float(life.game.climate.snowfall),float(life.game.climate.fog))
		var background_area: Rect2 = Rect2(ROOM.position-Vector2(0,40),ROOM.size+Vector2(0,40))
		if material_backplate.room_texture!=room_texture or material_backplate.texture_area!=background_area:
			material_backplate.room_texture = room_texture
			material_backplate.texture_area = background_area
			material_backplate.queue_redraw()
	if room_texture!=null and not authored_plan:
		if (not studio_authored() and building_kind() not in ["mescit","worship","mosque","chapel"]) or IMPORTED.has_custom_surface(material_room,"floor"):
			IMPORTED.surface(self,material_room,"floor",Rect2(185,171,910,424) if studio_authored() else Rect2(165,171,950,444))
		if (not studio_authored() and building_kind() not in ["mescit","worship","mosque","chapel"]) or IMPORTED.has_custom_surface(material_room,"wall"):
			IMPORTED.surface(self,material_room,"wall",Rect2(155,83,970,82),[Rect2(423,91,86,76),Rect2(713,91,86,76)])
			ART.windows(self,ROOM)
		for wall in interior_walls():
			var wall_imported := IMPORTED.surface(self,material_room,"wall",wall)
			if wall_imported: draw_rect(wall.grow(2),Color("382a20"),false,2)
			else: draw_rect(wall.grow(2),Color("382a20"))
			if not wall_imported: draw_rect(wall,Color("927653"))
	elif room_texture==null:
		ART.room(self,ROOM,material_room,interior_walls())
		if not FLOORPLANS.active(self): BUILDINGS.paint(self,building_kind(),material_room)
	if FLOORPLANS.active(self): FLOORPLANS.draw(self)
	elif life!=null:
		preload("res://scripts/visual/InteriorWindowLight.gd").draw(self,float(life.game.minute),float(life.game.climate.rain))
	if life!=null: life.broadcast_equipment.draw(self)
	if life!=null and current_floor==0 and life.worship.data().venues.get(life.state.data.region_id,"")==life.home_id:
		var imam: Vector2 = life.worship.leader_position(life.home_id,life.state.data.region_id)
		draw_circle(imam,28,Color(0.8,0.65,0.3,0.3))
		draw_string(ThemeDB.fallback_font,imam+Vector2(-35,-35),"İMAM YERİ",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("dec993"))
		for meeting in life.state.data.meetings.values():
			if not meeting is Dictionary or not meeting.has("worship"): continue
			if str(meeting.get("venue",""))!=life.home_id: continue
			var status: String = str(meeting.get("status",""))
			if status=="scheduled" and not meeting.get("attendee_ids",[]).is_empty():
				var until_prayer: int = maxi(0,ceili(float(meeting.starts_at)-life.state.now()))
				draw_string(ThemeDB.fallback_font,Vector2(400,102),"İBADETE %d DK · %d KİŞİ İÇERİDE BEKLİYOR" % [until_prayer,meeting.attendee_ids.size()],HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("a5dcc2"))
				break
			if status!="gathering": continue
			var local_elapsed: float = life.worship.ceremony_clock(meeting,life.state.now())
			var total: float = float(meeting.get("ceremony_minutes",60))
			draw_string(ThemeDB.fallback_font,Vector2(420,102),"İBADET: %d / %d DK (DÜNYADA 30 DK)" % [int(local_elapsed),int(total)],HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("e8d29c"))
			break
	var background_items: Array[Dictionary] = []
	for item in furniture:
		if item.has("studio_id"):
			if life!=null and INTERIOR_LAYERS.render_layer(item) in ["floor","wall"]:
				background_items.append(item)
			continue
		if int(item.type)==7:
			if life==null or not life.visuals.draw_furniture(self,7,_item_rect(item)): ART.furniture(self,7,_item_rect(item),false,false)
	background_items.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		var left_layer: String = INTERIOR_LAYERS.render_layer(a)
		var right_layer: String = INTERIOR_LAYERS.render_layer(b)
		if left_layer!=right_layer: return left_layer=="floor"
		if float(a.z)!=float(b.z): return float(a.z)<float(b.z)
		return float(a.y)<float(b.y))
	if life!=null:
		for item in background_items: life.interiors.draw(self,item)
	# Draw NPCs, the player, and solid furniture in one Y-sorted pass.
	# Previously every NPC was drawn after the player, making the player
	# appear to walk UNDER a villager regardless of real foot position.
	if life!=null: life.visual_props.draw(self)
	var render_order: Array[Dictionary] = []
	for index in _solid_order():
		var area: Rect2 = _item_rect(furniture[index])
		render_order.append({"kind":0,"y":area.end.y,"index":index})
	render_order.append({"kind":1,"y":seated_depth(actor_visual,seated),"index":-1})
	if life!=null:
		for guest in guest_frame:
			render_order.append({"kind":2,"y":seated_depth(guest_render_point(guest),float(guest_sitting.get(str(guest.id),0))>0.5),"guest":guest})
	render_order.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		if is_equal_approx(float(a.y),float(b.y)): return int(a.kind)<int(b.kind)
		return float(a.y)<float(b.y))
	for entry in render_order:
		match int(entry.kind):
			0:
				var index: int = int(entry.index)
				var area: Rect2 = _item_rect(furniture[index])
				if furniture[index].has("studio_id") and life!=null:
					life.interiors.draw(self,furniture[index])
				elif life==null or (int(furniture[index].type)==5 and chest_open and opened_chest==index) or not life.visuals.draw_furniture(self,int(furniture[index].type),area):
					ART.furniture(self,int(furniture[index].type),area,fire_lit,chest_open and opened_chest==index)
				if editing and index==selected: draw_rect(area.grow(4),Color("d8ba79"),false,1)
			1:
				_draw_actor()
			2:
				_draw_guest(entry.guest)
	preload("res://scripts/visual/LodgeTeaProps.gd").draw_cups(self)
	# Room-wide overlays execute once, after sorting—not once per render entry.
	if life!=null:
		for item in furniture:
			if int(item.type) not in [1,2,9]: continue
			var identifier: String = item.get("seat_id","")
			var caption := "Boş"
			if identifier==seats.player_seat: caption = "Sen"
			elif seats.occupants.has(identifier):
				var actor: int = int(seats.occupants[identifier])
				var person = life.requests.npc(actor)
				caption = ("Dolu: " if seats.seated(actor) else "Ayrıldı: ")+(str(person.data.name) if person!=null else str(actor))
			var area := _item_rect(item)
			draw_string(ThemeDB.fallback_font,area.position+Vector2(0,area.size.y+15),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("dec993"))
		if life.community.installed("workshop"):
			draw_rect(Rect2(1030,300,65,35),Color("977344"))
			draw_rect(Rect2(1045,290,30,18),Color("41484b"))
	if life!=null:
		# Ceiling ornaments composite after actors and respect editor z-order.
		var overhead: Array[Dictionary] = []
		for item in furniture:
			if item.has("studio_id") and INTERIOR_LAYERS.render_layer(item)=="ceiling":
				overhead.append(item)
		overhead.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
			if float(a.z)!=float(b.z): return float(a.z)<float(b.z)
			return float(a.y)<float(b.y))
		for item in overhead: life.interiors.draw(self,item)
	if fire_lit:
		for item in furniture:
			if int(item.type) == 4:
				var center := Vector2(float(item.x),float(item.y))+Vector2(0,45)
				for glow in range(4): draw_rect(Rect2(center-Vector2(60+glow*13,14),Vector2(120+glow*26,42+glow*9)),Color("edb95b05"))

func react_guest(id: int, kind: String) -> void:
	var key := str(id)
	if guest_animations.has(key):
		var animation=guest_animations[key]
		# Applause is authored standing; seated listeners nod instead.
		animation.react("nod" if kind=="clap" and animation.seated else kind)
	elif life!=null:
		var person=life.requests.npc(id)
		if person!=null: person.shared_animation.react(kind)
