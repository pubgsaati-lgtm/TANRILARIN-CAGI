extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	root.size = Vector2i(1440,900)
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.player.set_physics_process(false)
	game.v08_panel.sync(game.society,game.villagers)
	game.v08_panel.show()
	for index in range(6):
		game.v08_panel.platinum_view.select_page(index)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.test-runs/platinum-"+str(index)+".png")
	root.size = Vector2i(1280,720)
	game.v08_panel.platinum_view.select_page(0)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.test-runs/platinum-720.png")
	game.free()
	print("PLATINUM GPU PASS")
	quit()
