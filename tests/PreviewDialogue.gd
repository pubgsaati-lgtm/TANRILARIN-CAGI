extends SceneTree
func _initialize() -> void: call_deferred("run")
func capture(name: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.test-runs/"+name+".png")
func run() -> void:
	root.size = Vector2i(1280,720)
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.life.set_process(false)
	var person = game.life.requests.npc(1)
	person.position = game.player.position
	person.visible = true
	person.data.inside = false
	person.move_mode = "routine"
	game.life.state.data.known_people[str(person.data.uid)] = true
	game.life.requests.add_status(person.data,"illness",45,120)
	game.life.requests.add_status(person.data,"nightmare",25,180)
	game.life.quick.person(1)
	await capture("dialogue-person")
	assert(game.life.quick.get_global_rect().end.y<=720,"person modal fits viewport")
	game.life.dialogue.open_editor()
	await capture("dialogue-editor")
	assert(game.life.quick.get_global_rect().end.y<=720,"editor fits viewport")
	game.life.quick.scroller.scroll_vertical = 10000
	await capture("dialogue-editor-actions")
	game.life.quick.person(1)
	await capture("dialogue-person-after-editor")
	assert(game.life.quick.get_global_rect().end.y<=720,"modal shrinks after editor")
	game.free()
	quit()
