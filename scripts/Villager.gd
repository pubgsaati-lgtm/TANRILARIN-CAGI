extends Node2D
class_name CagiVillager
## V0.4: A citizen with a private home, visible commute, workplace and market routine.
signal arrived(villager: Node2D)
signal worked(villager: Node2D)

var data: Dictionary = {}
var destination: Vector2 = Vector2.ZERO
var route: PackedVector2Array = PackedVector2Array()
var route_index: int = 0
var path_solver: Callable
# Optional presentation-specific geometry; ordinary 2D games retain their grid.
var walk_validator: Callable
var move_mode: String = "routine"
var walk_speed: float = 65.0
const VILLAGE_WALK_MULTIPLIER := 0.78 # The same limit applies to older save profiles.
var walking: bool = false
var travel_scale: float = 1.0
var facing: int = 0
var frame_timer: float = 0.0
var frame_idx: int = 0
var sprite: Sprite2D
var physical_body: StaticBody2D
var physical_shape: CollisionShape2D
var intent_label: Label
var bubble: Label
var bubble_timer: float = 0.0
var tool_handle: Line2D
var tool_head: Line2D
var working_timer: float = 0.0
var pedestrian_retry := 0.0
var pedestrian_last_distance := INF
var health_bar: ProgressBar
var simulation_paused: bool = false
var status_speed := 1.0
var action_visual
var visual_skin := 0
var public_seat_requested: bool = false
var public_seat_active: bool = false
var public_seat_facing := 0
var work_cycle_active := false
var work_animation_time := 0.0
var shared_animation = preload("res://scripts/visual/SharedCharacterAnimation.gd").new()

func _ready() -> void:
	add_to_group("cagi_village_npc")

# Only move this actor, within its intended step budget. Never displace neighbours.
const PERSONAL_SPACE := 30.0
func _pedestrian_step_clear(target: Vector2) -> bool:
	var parent_node: Node = get_parent()
	var world_node: Node = parent_node.get_parent() if parent_node!=null else null
	var nav: AStarGrid2D = world_node.get("nav_grid") if world_node!=null else null
	var samples: int = maxi(1,int(ceilf(position.distance_to(target)/4.0)))
	for index in range(1,samples+1):
		var sample: Vector2 = position.lerp(target,float(index)/samples)
		if walk_validator.is_valid():
			if not walk_validator.call(sample): return false
		elif nav!=null:
			var cell := Vector2i(int(sample.x/32.0),int(sample.y/32.0))
			if not nav.is_in_boundsv(cell) or nav.is_point_solid(cell): return false
	for node in get_tree().get_nodes_in_group("cagi_village_npc"):
		if not node is CagiVillager: continue
		var other: CagiVillager = node as CagiVillager
		if other==self or not other.visible or other.data.get("dead",false) or other.data.get("inside",false): continue
		var original_distance: float = position.distance_to(other.position)
		var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(other.position,position,target)
		if original_distance<PERSONAL_SPACE-0.01:
			# A loaded overlap may separate, but cannot cross through the neighbour.
			if target.distance_to(other.position)<=original_distance+0.01 or nearest.distance_to(other.position)<original_distance-0.01: return false
		elif nearest.distance_to(other.position)<PERSONAL_SPACE-0.01: return false
	return true

func _nonoverlapping_step(next_position: Vector2, _delta: float) -> Vector2:
	if not is_inside_tree(): return next_position
	var step: Vector2 = next_position-position
	if step.length_squared()<0.000001: return position
	if _pedestrian_step_clear(next_position): return next_position
	# Both approaching pedestrians keep right. Side steps never increase speed.
	for angle in [PI/4.0,-PI/4.0,PI/2.0,-PI/2.0]:
		var candidate: Vector2 = position+step.rotated(angle)
		if _pedestrian_step_clear(candidate): return candidate
	# A blocked narrow passage is a wait, not a shove or an overlap.
	return position

func setup(profile: Dictionary, skin: int) -> void:
	visual_skin = skin
	data = profile.duplicate(true)
	name = "NPC_%s" % str(data.get("id", 0))
	position = Vector2(float(data.get("x", 0)), float(data.get("y", 0)))
	destination = position
	walk_speed = float(data.get("walk_speed", 59))
	sprite = Sprite2D.new()
	preload("res://scripts/CharacterVisual.gd").setup(sprite,data,skin)
	sprite.modulate = preload("res://scripts/CharacterVisual.gd").outfit_tint(data,skin)
	sprite.hframes = 4
	sprite.vframes = 4
	sprite.frame = 0
	sprite.offset = Vector2(0, -28)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	# Outdoor bodies block the player (player mask=2), not NPC pathfinding.
	physical_body = StaticBody2D.new()
	physical_body.collision_layer = 2
	physical_body.collision_mask = 0
	physical_shape = CollisionShape2D.new()
	var shape := CapsuleShape2D.new()
	shape.radius = 10.0
	shape.height = 23.0
	physical_shape.shape = shape
	physical_shape.position = Vector2(0,-10)
	physical_body.add_child(physical_shape)
	add_child(physical_body)
	action_visual = preload("res://scripts/life/ActionVisual.gd").new()
	action_visual.person = self
	add_child(action_visual)
	var uniform_visual = preload("res://scripts/life/UniformVisual.gd").new()
	uniform_visual.person = self
	add_child(uniform_visual)
	health_bar = ProgressBar.new()
	health_bar.position = Vector2(-25,-63)
	health_bar.size = Vector2(50,8)
	health_bar.min_value = 0
	health_bar.max_value = 100
	health_bar.show_percentage = false
	health_bar.visible = false
	health_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(health_bar)
	bubble = Label.new()
	bubble.text = ""
	bubble.position = Vector2(-65, -83)
	bubble.custom_minimum_size = Vector2(130, 0)
	bubble.size.x = 170
	bubble.position.x = -85
	bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bubble.add_theme_stylebox_override("normal",preload("res://scripts/V08Skin.gd").panel(Color("11151bf5"),Color("8b7044"),1))
	bubble.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bubble.add_theme_color_override("font_color", Color("fff0c7"))
	bubble.add_theme_color_override("font_shadow_color", Color(0,0,0,1))
	bubble.add_theme_font_size_override("font_size", 12)
	add_child(bubble)
	intent_label=Label.new()
	intent_label.position=Vector2(-85,-110)
	intent_label.add_theme_font_size_override("font_size",13)
	intent_label.add_theme_color_override("font_shadow_color",Color.BLACK)
	intent_label.add_theme_constant_override("shadow_offset_x",2)
	intent_label.add_theme_constant_override("shadow_offset_y",2)
	intent_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(intent_label)
	# Simple pixel-friendly held tool, swung while working.
	tool_handle = Line2D.new()
	tool_handle.points = PackedVector2Array([Vector2(11,-15),Vector2(25,-35)])
	tool_handle.width = 3.0
	tool_handle.default_color = Color("a57c52")
	tool_handle.antialiased = false
	tool_handle.visible = false
	add_child(tool_handle)
	tool_head = Line2D.new()
	tool_head.points = PackedVector2Array([Vector2(21,-39),Vector2(30,-30)])
	tool_head.width = 6.0
	tool_head.default_color = Color("abb7ac")
	tool_head.antialiased = false
	tool_head.visible = false
	add_child(tool_head)
	if bool(data.get("inside", false)):
		_set_inside_home()

func sync_after_load() -> void:
	if bool(data.get("dead",false)):
		if physical_shape!=null: physical_shape.set_deferred("disabled",true)
		visible = false
		move_mode = "dead"
		return
	if bool(data.get("inside",false)):
		position = Vector2(float(data.get("shelter_door_x",data["home_x"])),float(data.get("shelter_door_y",data["home_y"])))
		_set_inside_home()
	else:
		visible = true
		destination = position
		route = PackedVector2Array()
		route_index = 0
		move_mode = "routine"

func _set_inside_home() -> void:
	if physical_shape!=null: physical_shape.set_deferred("disabled",true)
	data["inside"] = true
	visible = false
	walking = false
	move_mode = "inside"
	destination = position
	route = PackedVector2Array()
	route_index = 0

func set_path_solver(solver: Callable) -> void:
	path_solver = solver

func go_to(where: Vector2, mode_name: String) -> void:
	if move_mode != mode_name or destination.distance_to(where)>=2:
		public_seat_requested = false
	# A citizen exits through their OWN door; never teleports to a random map point.
	if bool(data.get("inside", false)):
		if mode_name in ["home", "inside"]:
			return
		position = Vector2(float(data.get("shelter_door_x",data["home_x"])),float(data.get("shelter_door_y",data["home_y"])))
		for key in ["shelter_venue","shelter_door_x","shelter_door_y"]: data.erase(key)
		data["inside"] = false
		visible = true
		say("Evden çıkıyorum...", 2.4)
	if destination.distance_to(where) < 2.0 and move_mode == mode_name:
		return
	destination = where
	move_mode = mode_name
	working_timer = 0.0
	route = PackedVector2Array()
	route_index = 0
	if path_solver.is_valid():
		route = path_solver.call(position,where)
		if route.size() > 0:
			route_index = 0

func return_inside_if_near_door() -> void:
	if bool(data.get("inside",false)):
		return
	var door: Vector2 = Vector2(float(data["home_x"]), float(data["home_y"]))
	if position.distance_to(door) < 30.0:
		_set_inside_home()

func say(message: String, seconds: float = 3.0) -> void:
	if not visible:
		return
	bubble.text = message
	bubble_timer = seconds

func _process(delta: float) -> void:
	if intent_label!=null:
		intent_label.visible=visible and get_local_mouse_position().distance_to(Vector2(0,-30))<35
		if intent_label.visible: intent_label.text=preload("res://scripts/life/NpcIntent.gd").describe(self)
	# Hidden worship attendees and residents inside buildings have no exterior collider.
	# Re-enable only after their real E-door exit makes them visible.
	if physical_shape!=null:
		var should_block: bool = visible and not bool(data.get("dead",false)) and not bool(data.get("inside",false))
		if physical_shape.disabled==should_block: physical_shape.set_deferred("disabled",not should_block)
	if move_mode=="shop_visit": return
	if simulation_paused:
		return
	if work_cycle_active and (move_mode!="work" or bool(data.get("dead",false)) or bool(data.get("inside",false))):
		preload("res://scripts/CharacterVisual.gd").setup(sprite,data,visual_skin)
		sprite.frame = facing*4
		sprite.position.y = 0
		work_cycle_active = false
		work_animation_time = 0
	if bool(data.get("dead",false)):
		visible = false
		return
	if bool(data.get("inside",false)):
		return
	if move_mode == "down":
		health_bar.visible = true
		health_bar.value = int(data.get("hp",1))
		return
	health_bar.value = int(data.get("hp",100))
	var statuses: Dictionary = data.get("life_statuses",{})
	var condition_tint: Color = Color("b8a7c9") if statuses.has("nightmare") else (Color("b0c4a4") if statuses.has("illness") else Color.WHITE)
	sprite.modulate = preload("res://scripts/CharacterVisual.gd").outfit_tint(data,visual_skin)*condition_tint
	health_bar.visible = int(data.get("hp",100)) < 100 or move_mode == "attack"
	if bubble_timer > 0.0:
		bubble_timer -= delta
		if bubble_timer <= 0.0:
			bubble.text = ""
	var previous_position: Vector2 = position
	var waypoint: Vector2 = destination
	if route_index < route.size():
		waypoint = route[route_index]
		if position.distance_to(waypoint) < 9.0:
			route_index += 1
			waypoint = route[route_index] if route_index < route.size() else destination
	pedestrian_retry += delta
	if pedestrian_retry>=1.5 and position.distance_to(destination)>8:
		var remaining := position.distance_to(destination)
		if remaining>=pedestrian_last_distance-3.0: _repath_around_people()
		pedestrian_last_distance=remaining
		pedestrian_retry=0.0
	var dv: Vector2 = waypoint - position
	walking = dv.length() > 5.0 or route_index < route.size()
	if walking:
		var condition_speed: float = status_speed
		var movement_speed: float = walk_speed * VILLAGE_WALK_MULTIPLIER * condition_speed * travel_scale
		if not shared_animation.actor_for(data).is_empty():
			movement_speed = minf(movement_speed,preload("res://scripts/visual/CharacterGait.gd").pace(shared_animation.choose(data,true,false),dv))
		var step: Vector2 = dv.normalized() * movement_speed * preload("res://scripts/visual/CharacterGait.gd").multiplier() * delta
		var next_position: Vector2 = position+(step if step.length() < dv.length() else dv)
		position = _nonoverlapping_step(next_position,delta)
		if absf(dv.x) > absf(dv.y):
			facing = 2 if dv.x > 0.0 else 1
		else:
			facing = 0 if dv.y > 0.0 else 3
		frame_timer += delta*preload("res://scripts/visual/CharacterGait.gd").animation_multiplier()
		if frame_timer >= 0.13:
			frame_timer = 0.0
			frame_idx = (frame_idx + 1) % 4
		working_timer = 0.0
	else:
		if move_mode == "worship_to_meeting":
			# Mandatory stop: actual arrival at the meeting zone first, then
			# follow the preserved home/work address. Never teleport between legs.
			var onward: Vector2 = Vector2(float(data.get("worship_final_x",data.get("home_x",position.x))),float(data.get("worship_final_y",data.get("home_y",position.y))))
			var onward_mode: String = str(data.get("worship_final_mode","home"))
			for key in ["worship_final_x","worship_final_y","worship_final_mode"]:
				data.erase(key)
			go_to(onward,onward_mode if onward_mode in ["home","work"] else "home")
			return
		if move_mode == "worship_depart":
			move_mode = "routine"
		if move_mode == "home":
			position = destination
			_set_inside_home()
			return
		if move_mode == "arriving":
			move_mode = "waiting"
			arrived.emit(self)
		if move_mode in ["work","construction"]:
			# Actually perform a profession; Game.gd handles income and resources.
			working_timer += delta
			frame_timer += delta*preload("res://scripts/visual/CharacterGait.gd").animation_multiplier()
			if frame_timer >= 0.34:
				frame_timer = 0.0
				frame_idx = (frame_idx + 1) % 3
			if working_timer >= 5.0:
				working_timer -= 5.0
				if move_mode == "work": worked.emit(self)
		else:
			frame_idx = 0
	# Only actual displacement advances a walking pose, not an obstructed route.
	walking = position.distance_to(previous_position)>0.01
	var fighting: bool = move_mode == "attack" and not walking
	var using_tool: bool = fighting or (move_mode == "construction" and not walking) or (move_mode == "work" and not walking and str(data.get("job","")) in ["Oduncu","Marangoz","Demirci","Avcı","Madenci","Balıkçı","Çiftçi"])
	tool_handle.visible = fighting or (using_tool and move_mode == "construction")
	tool_head.visible = tool_handle.visible
	tool_head.default_color = Color("d5d5d4") if fighting else Color("abb7ac")
	if using_tool:
		var angle: float = sin(Time.get_ticks_msec()/120.0) * 0.65 if fighting else sin(working_timer * 5.0) * 0.30
		tool_handle.rotation = angle
		tool_head.rotation = angle
	if public_seat_requested and move_mode=="market" and not walking and position.distance_to(destination)<=6.0:
		facing=public_seat_facing
		if not public_seat_active:
			sprite.texture = preload("res://scripts/CharacterVisual.gd").seated_texture(data,visual_skin)
			sprite.hframes = 4
			sprite.vframes = 1
			public_seat_active = true
		sprite.frame = clampi(facing,0,3)
		sprite.position.y = 0.0
		tool_handle.hide()
		tool_head.hide()
		work_animation_time = 0.0
		_update_shared(delta,Vector2.ZERO,true)
		return
	if public_seat_active:
		preload("res://scripts/CharacterVisual.gd").setup(sprite,data,visual_skin)
		public_seat_active = false
	sprite.frame = facing * 4 + (frame_idx if walking else 0)
	# Painted work poses own body movement; idle fallback hands and feet stay anchored.
	sprite.position.y = 0.0
	var was_working := work_cycle_active
	work_cycle_active = false
	if move_mode=="work" and not walking and position.distance_to(destination)<=6.0:
		work_animation_time += delta*preload("res://scripts/visual/CharacterGait.gd").animation_multiplier()
		work_cycle_active = preload("res://scripts/WorkAnimation.gd").apply(sprite,data,visual_skin,work_animation_time,facing)
	else: work_animation_time = 0.0
	if work_cycle_active:
		sprite.position.y = 0
		tool_handle.hide()
		tool_head.hide()
	elif was_working:
		preload("res://scripts/CharacterVisual.gd").setup(sprite,data,visual_skin)
		sprite.frame = facing*4+(frame_idx if walking else 0)
	if not work_cycle_active: _update_shared(delta,position-previous_position)

func _update_shared(delta: float, movement: Vector2, sitting: bool=false) -> void:
	var model: String = shared_animation.actor_for(data)
	if model.is_empty(): return
	shared_animation.actor=model
	shared_animation.update(data,delta,movement,bubble_timer>0,sitting,false)
	if sitting: shared_animation.facing=facing
	shared_animation.apply(sprite)

func _repath_around_people() -> void:
	var world_node=get_parent().get_parent() if get_parent()!=null else null
	if world_node==null or not world_node.has_method("find_route"): return
	var nav: AStarGrid2D=world_node.get("nav_grid")
	if nav==null: return
	var start=Vector2i(int(position.x/32),int(position.y/32))
	var finish=Vector2i(int(destination.x/32),int(destination.y/32))
	var temporary: Array[Vector2i]=[]
	for other in get_tree().get_nodes_in_group("cagi_village_npc"):
		if other==self or not other.visible or other.data.get("inside",false): continue
		var center=Vector2i(int(other.position.x/32),int(other.position.y/32))
		for dx in range(-1,2):
			for dy in range(-1,2):
				var cell=center+Vector2i(dx,dy)
				if cell==start or cell==finish or not nav.is_in_boundsv(cell) or nav.is_point_solid(cell): continue
				if (Vector2(cell)*32+Vector2(16,16)).distance_to(other.position)>40: continue
				nav.set_point_solid(cell,true)
				temporary.append(cell)
	var replacement: PackedVector2Array=world_node.find_route(position,destination)
	for cell in temporary: nav.set_point_solid(cell,false)
	if not replacement.is_empty():
		route=replacement
		route_index=0
