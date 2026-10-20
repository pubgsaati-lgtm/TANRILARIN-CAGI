extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	root.size = Vector2i(1440,810)
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.voice_enabled = false
	game.player.set_physics_process(false)
	game.minute = 780.0
	game._refresh_environment()
	game._update_all_ui()
	game.info_toast.visible = false
	var camera := root.get_camera_2d()
	camera.position_smoothing_enabled = false
	for item in [["square",Vector2(1370,900)],["farms",Vector2(1840,1350)],["dock",Vector2(2260,1330)]]:
		game.player.position = item[1]
		camera.reset_smoothing()
		camera.force_update_scroll()
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.test-runs/props-"+item[0]+".png")
	game.free()
	print("VILLAGE PROPS GPU PASS")
	quit()
