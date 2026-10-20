extends SceneTree

func _initialize() -> void: call_deferred("run")

func capture(filename: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.test-runs/"+filename+".png")

func run() -> void:
	root.size = Vector2i(1280,720)
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.player.set_physics_process(false)
	game.player.position = Vector2(1355,1004)
	root.get_camera_2d().position_smoothing_enabled = false
	root.get_camera_2d().reset_smoothing()
	root.get_camera_2d().force_update_scroll()
	game.life.open("shops")
	await capture("life-shops")
	game.life.panel.open_page("people")
	await capture("life-people")
	game.life.panel.open_page("properties")
	await capture("life-properties")
	game.life.panel.open_page("targets")
	await capture("life-targets")
	game.life.close()
	game.life.regions.capture_current()
	game.life.regions.load_region("sile")
	game.player.position = Vector2(1050,900)
	root.get_camera_2d().reset_smoothing()
	root.get_camera_2d().force_update_scroll()
	await capture("life-sile")
	game.free()
	quit(0)
