extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	root.size = Vector2i(1280,720)
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.coins = 100
	game._v07_action("home_buy",{})
	game._v07_enter_home()
	game.v07_home.configure([
		{"type":7,"x":640,"y":390,"rotation":0},
		{"type":6,"x":275,"y":240,"rotation":0},
		{"type":6,"x":1000,"y":240,"rotation":0},
		{"type":1,"x":640,"y":250,"rotation":0},
		{"type":3,"x":350,"y":410,"rotation":0},
		{"type":5,"x":940,"y":510,"rotation":0},
		{"type":4,"x":960,"y":380,"rotation":0},
		{"type":9,"x":550,"y":460,"rotation":0},
		{"type":9,"x":730,"y":460,"rotation":0}
	],false)
	game.v07_home.actor_position = Vector2(640,420)
	game.v07_home.actor_visual = Vector2(640,420)
	game.v07_home.set_fire_lit(true)
	game.v07_home.queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.test-runs/lodge-demo.png")
	game.free()
	quit()
