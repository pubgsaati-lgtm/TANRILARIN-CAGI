extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var state = game.life.state
	var saved: Dictionary = state.snapshot()
	var success: bool = state.restore(saved).is_empty()
	var bad: Dictionary = saved.duplicate(true)
	bad.community.broadcast = {"until":"broken"}
	success = success and not state.restore(bad).is_empty() and state.snapshot() == saved
	bad = saved.duplicate(true)
	bad.community.garments = ["broken"]
	success = success and not state.restore(bad).is_empty() and state.snapshot() == saved
	var legacy: Dictionary = saved.duplicate(true)
	for field in ["community","businesses","population"]: legacy.erase(field)
	success = success and state.restore(legacy).is_empty()
	game.life.community.initialize()
	success = success and game.life.community.data().uniform_stock == 0
	game.free()
	if success: print("CommunityPersistenceTest PASS")
	else: push_error("Community save validation failed")
	quit(0 if success else 1)
