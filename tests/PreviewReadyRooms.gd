extends SceneTree
func _initialize(): call_deferred("run")
func capture(path: String):
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
func run():
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.home_owned = true
	game._v07_enter_home()
	var helper = load("res://scripts/life/ReadyBuildings.gd")
	for key in ["village","farm","merchant","dergah"]:
		var property: Dictionary = {"layout":[],"furnished":false,"ready_preset":key}
		helper.furnish(property,key)
		game.life.state.data.properties[game.life.home_id].ready_preset = key
		game.life.state.data.properties[game.life.home_id].building_kind = "dergah" if key=="dergah" else "house"
		game.v07_home.configure(property.layout,false)
		game.minute=720
		game.v07_home.queue_redraw()
		await capture("res://.test-runs/ready-"+key+".png")
	game.queue_free()
	await process_frame
	quit(0)
