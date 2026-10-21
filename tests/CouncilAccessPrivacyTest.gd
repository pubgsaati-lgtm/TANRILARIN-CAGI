extends SceneTree
## A visible label is not authorization. GUI dispatch rejects restricted actions.
const GAME := preload("res://scripts/Game.gd")
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var game = GAME.new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var denied: Dictionary = game._v08_access("debate")
	if denied.ok or game._v08_access("role").ok:
		push_error("LOCKED ACTIONS ARE EXPOSED ON FRESH CHARACTER")
		quit(1);return
	var unknown = game.villagers[0]
	game.life.state.data.known_people[str(unknown.data.uid)] = false
	game.society.feedback = [str(unknown.data.name)+": beni tanımıyorsun"]
	game.v08_panel.sync(game.society,game.villagers)
	if game.v08_panel.report.text.contains(str(unknown.data.name)):
		push_error("UNKNOWN NPC NAME LEAKED TO COUNCIL REPORT")
		quit(1);return
	for name in ["debate","rival_peace"]:
		if not game.v08_panel.rival_buttons[name].disabled:
			push_error("RIVAL BUTTON AVAILABLE WITHOUT PROGRESSION")
			quit(1);return
	game.queue_free()
	await process_frame
	print("CouncilAccessPrivacyTest PASS")
	quit(0)
