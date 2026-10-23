extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.home_owned = true
	game._v07_enter_home()
	var room = game.v07_home
	room.configure([{"type":1,"x":500,"y":300,"rotation":0}],false)
	room.actor_position = Vector2(500,300)
	room.actor_visual = room.actor_position
	room.seated = true
	check(room.seated_depth(room.actor_visual,true)>room._item_rect(room.furniture[0]).end.y,"seated actor must draw above sofa")
	check(room.seated_depth(Vector2(500,250),false)==250,"standing actor preserves depth")
	var ornament: Dictionary = {"type":3,"studio_id":"ornament","asset":"res://assets/packs/room-kit/candle.png","x":500,"y":300,"width":40,"height":50,"angle":0,"z":0,"solid":false,"collision":{"width":40,"height":50},"behavior":"decor","flip_x":false,"flip_y":false,"layer":"wall"}
	room.furniture.append(ornament)
	check(room._valid_placement(0),"wall ornament must not block floor furniture")
	room.furniture.pop_back()
	room.queue_redraw()
	if DisplayServer.get_name()!="headless":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.test-runs/interior-presentation.png")
	game.free()
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("InteriorPresentationTest PASS")
	quit(0 if failures.is_empty() else 1)
