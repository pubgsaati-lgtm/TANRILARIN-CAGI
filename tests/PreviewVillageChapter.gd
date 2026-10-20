extends SceneTree
func _initialize() -> void: call_deferred("run")
func capture(label: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.test-runs/chapter-"+label+".png")
func run() -> void:
	root.size=Vector2i(1440,810)
	var game=load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.player.set_physics_process(false)
	for person in game.villagers: person.set_process(false)
	game.minute=1140
	game.info_toast.hide()
	var chapter=game.life.chapter
	var visits=game.life.visits
	chapter.data().grain_stage=3
	chapter.data().repair_stage=5
	chapter.data().evidence=true
	chapter.data().mill_repaired=true
	chapter.data().feast_stage=2
	for id in [1,2,8]:
		var person=game.life.requests.npc(id)
		person.data.inside=false
		person.position=chapter.INN_DOOR
		person.visible=true
		person.move_mode="routine"
		game.life.state.data.known_people[str(person.data.uid)]=true
	game.player.position=chapter.INN_DOOR
	assert(visits.enter("karakuyu.inn").ok)
	visits.room.actor_position=Vector2(640,520)
	visits.room.target=visits.room.actor_position
	await capture("inn")
	visits.room.actor_position=Vector2(875,430)
	visits.room.target=visits.room.actor_position
	chapter.show_person(8)
	await capture("dialogue")
	visits.close()
	game.minute=660
	game.player.position=chapter.MILL_DOOR
	assert(visits.enter("karakuyu.mill").ok)
	await capture("mill")
	visits.close()
	game._refresh_environment()
	game.player.position=chapter.MILL_DOOR+Vector2(0,60)
	root.get_camera_2d().position_smoothing_enabled=false
	root.get_camera_2d().reset_smoothing()
	root.get_camera_2d().force_update_scroll()
	await capture("exterior")
	game.life.open("stories")
	await capture("journal")
	game.free()
	print("VILLAGE CHAPTER GPU PASS")
	quit()
