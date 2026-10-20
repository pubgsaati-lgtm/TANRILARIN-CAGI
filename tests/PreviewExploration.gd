extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	root.size = Vector2i(1440,810)
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.player.set_physics_process(false)
	game.player.position = Vector2(1250,1500)
	game.life.journey.begin()
	game.life.journey.data().x = 1400.0
	game.life.journey.data().y = 400.0
	game.life.exploration.clue("cave_map")
	game.life.requests.add_status(game.life.exploration.data().player,"struck",55,720)
	game.life.journey.interact()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.test-runs/exploration-gpu.png")
	for site in ["dig","fairy","angel"]:
		game.life.journey.data().x = game.life.exploration.SITES[site].x
		game.life.journey.data().y = game.life.exploration.SITES[site].y
		game.life.journey.hint = game.life.exploration.NAMES[site]
		game.life.journey.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.test-runs/exploration-"+site+"-gpu.png")
	game.free()
	print("EXPLORATION GPU PASS")
	quit()
