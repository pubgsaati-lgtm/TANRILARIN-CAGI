extends SceneTree
func _initialize() -> void: call_deferred("run")
func capture(name: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.test-runs/founder-"+name+".png")
func run() -> void:
	root.size = Vector2i(1280,720)
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	await capture("outside")
	game.player.set_physics_process(false)
	game.player.founder_animation.travel(0.2,Vector2(10,-10),84.0)
	game.player.founder_animation.apply(game.player.sprite,6)
	await capture("diagonal-outside")
	game.coins = 100
	game._v07_action("home_buy",{})
	game._v07_enter_home()
	var room = game.v07_home
	room.set_process(false)
	var items: Array = [
		{"type":1,"x":900,"y":300,"width":170,"height":130,"asset":"res://assets/packs/dergah-kit/divan.png","behavior":"seat","seatable":true,"studio_id":"preview_divan","seat_boxes":[{"x":0,"y":0,"width":90,"height":30}],"rotation":0},
		{"type":9,"x":600,"y":400,"width":75,"height":60,"asset":"res://assets/packs/dergah-kit/cushion.png","behavior":"seat","seatable":true,"studio_id":"preview_cushion","layer":"floor","rotation":0}
	]
	for item in items:
		item.merge({"angle":0,"flip_x":false,"flip_y":false,"z":0,"solid":false,"collision":{"width":80,"height":40},"effect":{"kind":"none","x":0,"y":0,"scale":1}},false)
	room.configure(items,false)
	room.actor_position = Vector2(640,500)
	room.actor_visual = room.actor_position
	room.queue_redraw()
	await capture("inside")
	room.founder_animation.travel(0.2,Vector2(10,-10),130.0)
	room.facing = 6
	room.queue_redraw()
	await capture("diagonal-inside")
	room.facing = 0
	room.selected = 0
	room.seats.claim_player(0)
	room.seated = true
	room.founder_animation.sit(false)
	room.founder_animation.step(10,false)
	room.actor_position = Vector2(900,300)
	room.actor_visual = room.actor_position
	room.queue_redraw()
	await capture("chair")
	room.actor_visual = Vector2(600,400)
	room.founder_animation.sit(true)
	room.queue_redraw()
	await capture("floor")
	game.free()
	quit()
