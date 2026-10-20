extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var world = load("res://scripts/World.gd").new()
	world.world_size = Vector2(3300,1664)
	root.add_child(world)
	await process_frame
	var ground = world.get_node_or_null("PainterlyGround")
	if ground == null:
		push_error("MAIN VISUAL FAIL: textured surface layer missing")
		quit(1)
		return
	if ground.get_node_or_null("ExpansionPlotMarkers") == null:
		push_error("MAIN VISUAL FAIL: expanded settlement plot markers are covered")
		quit(1)
		return
	var doors: Array = []
	for i in world.home_positions.size(): doors.append(world.home_door(i))
	var route: PackedVector2Array = world.find_route(Vector2(1250,900), Vector2(1355,1004))
	var state := {"wetness":0.85,"snow_cover":0.4,"clouds":0.7,"wind":0.6}
	var original := state.duplicate(true)
	world.apply_environment(23.0, 23, "Kış", state)
	assert(state == original, "Rendering must never write into climate data")
	assert(is_equal_approx(float(ground.materials["stone"].get_shader_parameter("wetness")),0.85))
	assert(is_equal_approx(float(ground.materials["stone"].get_shader_parameter("snow_amount")),0.4))
	for i in world.home_positions.size(): assert(world.home_door(i) == doors[i])
	assert(world.find_route(Vector2(1250,900), Vector2(1355,1004)) == route)
	assert(world.town_objects[0].get_child(0).texture.resource_path.begins_with("res://assets/visual/buildings/"))
	assert(world.lights[0].shadow_enabled)
	var cottage = world.show_cottage(world.COTTAGE_SITE)
	assert((cottage.lamp.shadow_item_cull_mask & cottage.get_node("VisualShadow").occluder_light_mask) == 0, "Cottage must not shadow its own enclosed lamp")
	var player = load("res://scripts/Player.gd").new()
	root.add_child(player)
	await process_frame
	assert(player.sprite.hframes == 4 and player.sprite.vframes == 4)
	assert(player.move_speed == 145.0)
	var weather = load("res://scripts/WeatherFX.gd").new()
	root.add_child(weather)
	weather.set_climate({"fog":0.8,"wind":0.6},23.0)
	assert(weather.fog_layer.visible)
	assert(weather.fog_layer.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	weather.set_climate({"fog":0.0},12.0)
	assert(not weather.fog_layer.visible, "Clear weather must remove fog completely")
	weather.free()
	player.free()
	world.free()
	print("MAIN VISUAL PASS: textures, climate read-only, original doors/navigation, four-direction player")
	quit()
