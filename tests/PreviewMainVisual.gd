extends SceneTree

func _initialize() -> void: call_deferred("run")

func capture(label: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.test-runs/"+label+".png")

func run() -> void:
	root.size = Vector2i(1440,810)
	DirAccess.make_dir_recursive_absolute("res://.test-runs")
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.voice_enabled = false
	game.player.set_physics_process(false)
	game.player.position = Vector2(1450,810)
	var camera := root.get_camera_2d()
	camera.position_smoothing_enabled = false
	camera.reset_smoothing()
	camera.force_update_scroll()
	game.minute = 780.0
	game._refresh_environment()
	game._update_all_ui()
	game.info_toast.visible = false
	await capture("main-visual-day")
	game.minute = 1380.0
	game._refresh_environment()
	game._update_all_ui()
	await capture("main-visual-night")
	game.world.apply_environment(17,game.day,"Sonbahar",{"wetness":0.95,"clouds":0.75,"rain":0.8,"snow_cover":0.0})
	await capture("main-visual-wet")
	game.weather_overlay.set_climate({"fog":0.8,"wind":0.3,"wind_direction":0.4},17)
	await capture("main-visual-fog")
	game.weather_overlay.set_climate({"fog":0.0},13)
	game._v07_action("home_buy",{})
	game.player.position = game.home_pos+Vector2(0,32)
	camera.reset_smoothing()
	camera.force_update_scroll()
	game.minute = 780
	game._refresh_environment()
	game._update_all_ui()
	await capture("main-visual-house")
	game._hud_interact()
	game.v07_home.actor_position = Vector2(690,490)
	game._v07_home_action("fire",{})
	await capture("main-visual-interior")
	game.free()
	print("MAIN VISUAL GPU PASS")
	quit()
