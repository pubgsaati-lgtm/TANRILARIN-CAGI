extends SceneTree
func _initialize() -> void: call_deferred("run")
func capture(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.test-runs/urgent-"+name+".png")
func run() -> void:
	root.size=Vector2i(1280,720)
	var game=load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.voice_enabled=false
	game.player.set_physics_process(false)
	for person in game.villagers: person.set_process(false)
	game.player.position=game.world.stage_speaker_position()
	root.get_camera_2d().position_smoothing_enabled=false
	root.get_camera_2d().force_update_scroll()
	game.life.sync_presentation()
	game._update_all_ui()
	await capture("stage-hud")
	game.player.position=game.life.zones.center("karakuyu","cemetery")+Vector2(0,80)
	root.get_camera_2d().force_update_scroll()
	await capture("cemetery")
	game.player.position=game.life.zones.center("karakuyu","hunting")
	root.get_camera_2d().force_update_scroll()
	await capture("animals")
	game.life.village_map.show_map()
	await capture("map")
	game.life.village_map.hide()
	game._v07_enter_home()
	game.v07_home.actor_position=Vector2(670,420)
	await process_frame
	game.life.quick.desk()
	game.life.sync_presentation()
	await capture("desk")
	print("URGENT_GPU_PREVIEWS_PASS")
	quit()
