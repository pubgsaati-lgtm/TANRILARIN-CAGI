extends SceneTree
const GAME := preload("res://scripts/Game.gd")
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var game = GAME.new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var view = game.v08_panel.platinum_view
	if not view.detail.get_parent() is ScrollContainer:
		push_error("COUNCIL DETAILS ARE NOT SCROLLABLE")
		quit(1);return
	if game.v08_panel.notice.clip_text or not game.v08_panel.notice.autowrap_mode==TextServer.AUTOWRAP_WORD_SMART:
		push_error("COUNCIL NOTICES CLIPPED")
		quit(1);return
	for dimensions in [Vector2(1280,720),Vector2(1440,810)]:
		view.size = dimensions
		view.fit_canvas()
		if view.canvas.position.x < -0.01 or view.canvas.position.y < -0.01:
			push_error("COUNCIL ART OVERFLOWS VIEWPORT")
			quit(1);return
	game.queue_free()
	await process_frame
	print("PlatinumReadabilityTest PASS")
	quit(0)
