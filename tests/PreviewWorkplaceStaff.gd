extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	for person in game.villagers: person.set_process(false)
	var staff = game.life.workplace_staff
	for person in game.villagers:
		if not staff.has_contract(person.data):
			person.data.employment = "unemployed"
			if staff.hire("karakuyu.butcher",int(person.data.id)).ok: break
	game.life.village_map.show_map()
	var legend = game.life.village_map.legend
	for child in legend.get_children():
		if child is Button and child.text.contains("Kasap"):
			child.pressed.emit()
	await process_frame
	await RenderingServer.frame_post_draw
	var image = root.get_texture().get_image()
	image.save_png("res://.test-runs/workplace-map.png")
	game.free()
	quit()
