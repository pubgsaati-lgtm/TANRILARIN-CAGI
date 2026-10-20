extends SceneTree
func _initialize() -> void: call_deferred("run")
func capture(filename: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.test-runs/"+filename+".png")
func run() -> void:
	root.size = Vector2i(1280,720)
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.info_toast.hide()
	game._update_all_ui()
	await capture("clean-world")
	game.omens.rules.set_amount("food.bread",3)
	game.omens.rules.set_amount("food.water",2)
	game.omens.rules.set_amount("food.raw_meat",1)
	game.omens.rules.set_amount("core.wax",4)
	game.life.panel.selected_item = "food.bread"
	game.life.open("inventory")
	await capture("clean-inventory")
	game.life.close()
	game._open_v07(0)
	await capture("clean-book")
	game.free()
	quit()
