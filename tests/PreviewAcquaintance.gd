extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	root.size = Vector2i(1280,720)
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.life.state.data.known_people.clear()
	game.v08_panel.sync(game.society,game.villagers)
	game.v08_panel.tabs.current_tab = 1
	game.v08_panel.show()
	game.life.sync_presentation()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.test-runs/acquaintance-panel.png")
	game.free()
	quit()
