extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	game.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(game)
	await process_frame
	var mystery = game.life.mystery
	mystery._enter("region")
	mystery.expanded().region = "spring"
	mystery.expanded().room = 2
	mystery.expanded().evidence = ["spring:0","spring:1","spring:2"]
	mystery.expanded().selected = "rain_wave"
	game.life.mystery_panel.open_chapter()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.test-runs/mystery-panel-preview.png")
	for region in ["sanctum","barrow","spring","observatory"]:
		mystery.expanded().region = region
		mystery.expanded().room = 0
		mystery.expanded().selected = ""
		game.life.mystery_panel._refresh()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.test-runs/mystery-portrait-"+region+".png")
	quit()
