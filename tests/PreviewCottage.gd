extends SceneTree

func _initialize() -> void:
	call_deferred("run")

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
	game.voice_enabled = false
	game._v07_action("home_buy",{})
	game.player.position = game.home_pos+Vector2(0,32)
	game.player.set_physics_process(false)
	var camera: Camera2D = root.get_camera_2d()
	camera.position_smoothing_enabled = false
	camera.reset_smoothing()
	camera.force_update_scroll()
	game.minute = 780.0
	game._refresh_environment()
	game._update_all_ui()
	game.info_toast.visible = false
	await capture("cottage-exterior")
	game._hud_interact()
	game.v07_home.actor_position = Vector2(690,490)
	game._v07_home_action("fire",{})
	await capture("cottage-interior")
	game.v07_home.actor_position = Vector2(540,445)
	game.v07_home.interact()
	await capture("cottage-seated")
	game.v07_home.toggle_edit()
	await capture("cottage-edit")
	game.queue_free()
	await process_frame
	quit(0)
