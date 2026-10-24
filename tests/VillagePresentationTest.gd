extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.player.set_physics_process(false)
	game.founder_display_name = "Mehmet"
	game._update_all_ui()
	var hud = game.hud_chrome
	var ok: bool = hud.founder_name.text=="Mehmet" and hud.founder_rank.text==game.life.career.rank_name()
	ok = ok and hud.founder_atlas.atlas==game.player.sprite.texture and hud.founder_atlas.region.size.y<40
	ok = ok and game.world.PUBLIC_SEATS.size()==4
	if DisplayServer.get_name()!="headless":
		game.player.position = Vector2(1250,940)
		var camera: Camera2D = root.get_camera_2d()
		camera.position_smoothing_enabled = false
		camera.reset_smoothing()
		camera.force_update_scroll()
		game.minute = 720
		game._refresh_environment()
		game.info_toast.hide()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.test-runs/village-presentation.png")
	game.free()
	if ok: print("VillagePresentationTest PASS")
	else: push_error("HUD identity, portrait crop or bench layout failed")
	quit(0 if ok else 1)

