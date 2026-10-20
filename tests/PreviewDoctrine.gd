extends SceneTree
func _initialize() -> void: call_deferred("run")
func capture(label:String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.test-runs/belief-"+label+".png")
func run() -> void:
	root.size=Vector2i(1440,810)
	var game=load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false); game.player.set_physics_process(false)
	for person in game.villagers: person.set_process(false)
	game.cult_created=true
	game.life.doctrine.rule("Alkol yasak","alcohol",true)
	game.life.doctrine.rule("Gece sokağa çıkma","curfew",true,22,6)
	game.life.doctrine.rule("İbadet sırasında yüksek sesle konuşma","custom",true)
	for person in game.villagers:
		game.life.state.data.known_people[str(person.data.uid)]=true
	game.info_toast.hide()
	game.life.open("doctrine")
	await capture("rules")
	game.life.panel.context.section="people"; game.life.panel.render()
	await capture("people")
	game.life.close()
	game.life.dialogue.open_editor()
	await capture("editor")
	game.free()
	quit()
