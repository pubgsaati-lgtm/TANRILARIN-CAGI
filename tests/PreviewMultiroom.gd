extends SceneTree
## GPU visual acceptance; use isolated APPDATA and a hidden window.
func _initialize(): call_deferred("run")
func capture(filename: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var result: int = root.get_texture().get_image().save_png("res://.test-runs/"+filename+".png")
	assert(result==OK,"preview PNG written")
	print("PREVIEW "+filename)
func run() -> void:
	root.size = Vector2i(1280,720)
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.voice_enabled = false
	game.home_owned = true
	game.minute = 720
	game._v07_enter_home()
	var room = game.v07_home
	var ready = load("res://scripts/life/ReadyBuildings.gd")
	var floorplans = load("res://scripts/life/FloorplanRooms.gd")
	var original: Dictionary = game.life.state.data.properties[game.life.home_id].duplicate(true)
	for key in ["rich_1","rich_3","normal_1","dergah_2floor"]:
		var property: Dictionary = original.duplicate(true)
		property.layout = []
		property.furnished = false
		property.ready_preset = key
		property.building_kind = ready.catalog()[key].building_kind
		property.name = ready.catalog()[key].name
		property.fire_lit = true
		ready.furnish(property,key)
		game.life.state.data.properties[game.life.home_id] = property
		for index in range(floorplans.catalog()[key].floors.size()):
			for door in floorplans.catalog()[key].floors[index].doors:
				property.floor_doors[str(index)][str(door.id)] = true
		room.configure(property.layout,false)
		room.actor_position = Vector2(640,565)
		room.actor_visual = room.actor_position
		room.queue_redraw()
		await capture("multiroom-"+key+"-ground")
		if key=="dergah_2floor":
			assert(floorplans.switch_floor(room,1))
			await capture("multiroom-"+key+"-upper")
	game.queue_free()
	await process_frame
	quit(0)
