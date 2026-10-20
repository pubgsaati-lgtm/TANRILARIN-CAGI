extends SceneTree
func _initialize() -> void: call_deferred("run")
func capture(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.test-runs/"+name+".png")
func run() -> void:
	root.size = Vector2i(1280,720)
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	game.set_process(false)
	await process_frame
	game.coins = 1000
	game.voice_enabled = false
	game.life.community.enable()
	game._v07_install_home()
	game._v07_enter_home()
	for kind in ["house","village_house","mescit","dergah","tekke"]:
		game.life.state.data.properties[game.life.home_id].building_kind = kind
		game.v07_home.configure(game.life.housing.basic_layout(),false)
		await capture("interior-"+kind)
	game.life.panel.open_page("housing")
	await capture("expansion-housing")
	game.free()
	quit(0)
