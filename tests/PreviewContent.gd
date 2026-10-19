extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.size = Vector2i(1280,720)
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.voice_enabled = false
	for index in range(3):
		game.villagers[index].data.follower = true
		game.villagers[index].data.loyalty = 100
	game._open_v08()
	game.v08_panel.tabs.current_tab = game.v08_panel.tabs.get_tab_count()-1
	var panel = game.v08_panel.content_view
	panel.category.select(1)
	panel.refresh(true)
	panel.results.select(1)
	panel.choose(1)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://.test-runs")
	root.get_texture().get_image().save_png("res://.test-runs/content-screen.png")
	var scroll = game.v08_panel.tabs.get_current_tab_control()
	scroll.scroll_vertical = 1000
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.test-runs/content-bottom.png")
	game.queue_free()
	await process_frame
	quit(0)
