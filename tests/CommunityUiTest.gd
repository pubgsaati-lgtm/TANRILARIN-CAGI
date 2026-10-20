extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	for page in ["community","gatherings","settlement","housing"]:
		game.life.panel.open_page(page)
		await process_frame
		if game.life.panel.body.get_child_count()<2:
			push_error("Missing UI: "+page)
			quit(1)
	game.free()
	print("CommunityUiTest PASS")
	quit(0)
