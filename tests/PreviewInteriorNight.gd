extends SceneTree
func _initialize() -> void: call_deferred("run")
func capture(label: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.test-runs/interior-"+label+".png")
func run() -> void:
	root.size = Vector2i(1280,720)
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.coins = 100
	game._v07_action("home_buy",{})
	game._v07_enter_home()
	var room = game.v07_home
	room.set_process(false)
	room.material_lighting.set_process(false)
	var items: Array = game.life.interiors.rooms.get("karakuyu.toolkit_ready_dergah_1",[]).duplicate(true)
	for item in items:
		item.studio_id = item.id
		item.type = {"decor":7,"seat":1,"bookshelf":6,"fireplace":4,"altar":3,"door":3,"bed":0}.get(item.behavior,7)
		item.rotation = 0
	room.configure(items,false)
	room.actor_position = Vector2(640,510)
	room.actor_visual = room.actor_position
	game.minute = 720
	room.material_lighting._process(0.3)
	room.queue_redraw()
	await capture("day")
	game.minute = 0
	for item in room.furniture:
		if room.LAMPS.can_toggle(item): room.LAMPS.set_enabled(room,item,false)
	room.material_lighting._process(0.3)
	room.queue_redraw()
	await capture("night-off")
	for item in room.furniture:
		if room.LAMPS.can_toggle(item): room.LAMPS.set_enabled(room,item,true)
	room.material_lighting._process(0.3)
	room.queue_redraw()
	await capture("night-on")
	game.free()
	quit()
