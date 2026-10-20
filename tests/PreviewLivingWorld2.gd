extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	root.size = Vector2i(1280,720)
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.villagers[0].data.money = 0
	game.villagers[0].position = game.player.position
	game.villagers[0].visible = true
	game.life.stories.accept(0,"aid")
	game.life.open("people",{"npc":0})
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.test-runs/living-world-2.png")
	game.life.close()
	game.life.regions.load_region("sile")
	game.player.position = Vector2(1300,900)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.test-runs/sile-world-2.png")
	game.free()
	quit()
