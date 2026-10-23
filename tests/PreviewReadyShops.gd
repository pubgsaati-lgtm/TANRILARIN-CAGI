extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	for person in game.villagers: person.set_process(false)
	game.minute = 600
	for entry in [[3,"tailor"],[6,"carpenter"],[5,"herbalist"]]:
		var id: String = "karakuyu.business_"+str(entry[0])
		var owner = game.villagers[int(entry[0])]
		owner.data.life_statuses.clear()
		owner.data.inside = false
		owner.move_mode = "work"
		owner.position = game.life.visits.door_point(game.life.visits.doors[id])
		game.player.position = owner.position
		game.life.visits.enter(id)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.test-runs/shop-"+str(entry[1])+".png")
		game.life.visits.close()
	game.free()
	quit()
