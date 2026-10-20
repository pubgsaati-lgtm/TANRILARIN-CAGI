extends SceneTree
func _initialize() -> void: call_deferred("run")
func capture(filename: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.test-runs/"+filename+".png")
func run() -> void:
	root.size = Vector2i(1280,720)
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	game.set_process(false)
	await process_frame
	game.voice_enabled = false
	game.coins = 500
	game.cult_created = true
	game.life.community.enable()
	game.life.panel.open_page("community")
	await capture("community-equipment")
	game.life.close()
	game._v07_install_home()
	game._v07_enter_home()
	game.v07_home.configure([],false)
	game.life.community.install("microphone")
	game.life.community.install("speaker")
	game.life.community.install("workshop")
	for person in game.villagers:
		person.position = game.home_pos+Vector2(0,30)
		person.data.follower = true
		person.data.trust = 90
		person.data.life_statuses.clear()
		person.data.uniform = game.life.community.data().uniform.duplicate(true)
	game.life.gatherings.broadcast("Birlik ve yardımlaşma için toplandık.","speaker",50)
	game.life.gatherings.advance(game.life.state.now()+2)
	await create_timer(4).timeout
	await capture("community-indoor-sermon")
	game.free()
	quit(0)
