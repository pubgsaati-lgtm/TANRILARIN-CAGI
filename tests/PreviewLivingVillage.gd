extends SceneTree
func _initialize() -> void: call_deferred("run")
func capture(label: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.test-runs/living-"+label+".png")
func run() -> void:
	root.size=Vector2i(1440,810)
	var game=load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.player.set_physics_process(false)
	for person in game.villagers: person.set_process(false)
	game.minute=660
	game._refresh_environment()
	game.info_toast.hide()
	var visits=game.life.visits
	for suffix in ["butcher","market","smith"]:
		var identifier="karakuyu."+suffix
		var door: Dictionary=visits.shop_door(identifier)
		var owner=visits.resident(door)
		owner.data.inside=false
		owner.data.dead=false
		owner.move_mode="work"
		owner.position=visits.door_point(door)
		owner.visible=true
		game.player.position=visits.door_point(door)
		var outcome: Dictionary=visits.enter(identifier)
		assert(outcome.ok,str(outcome))
		visits.room.actor_position=Vector2(640,445)
		await capture(suffix)
		visits.use_keeper()
		await capture(suffix+"-trade")
		visits.close()
	game.player.position=Vector2(1350,900)
	root.get_camera_2d().position_smoothing_enabled=false
	root.get_camera_2d().reset_smoothing()
	root.get_camera_2d().force_update_scroll()
	await capture("village")
	game.free()
	print("LIVING GPU PASS")
	quit()
