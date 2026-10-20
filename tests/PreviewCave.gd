extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	root.size = Vector2i(1440,810)
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.life.set_process(false)
	game.player.position = Vector2(1250,1500)
	game.life.journey.begin()
	game.life.exploration.clue("cave_map")
	game.life.journey.data().x = 1400
	game.life.journey.data().y = 400
	game.life.journey.interact()
	game.life.exploration.cave().y = 400
	game.life.journey.queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.test-runs/cave-interior-gpu.png")
	print("CAVE_PREVIEW_PASS")
	game.free()
	quit()
