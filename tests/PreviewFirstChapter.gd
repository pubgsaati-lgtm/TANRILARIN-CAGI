extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.life.first_chapter.show_journal()
	await process_frame
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png("res://.test-runs/chapter-journal.png")
	game.queue_free()
	await process_frame
	quit(0 if err==OK else 1)
