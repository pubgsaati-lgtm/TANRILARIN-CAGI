extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	if game.life.get("progression")==null:
		push_error("progression module missing")
		game.free()
		quit(1)
		return
	var success: bool = not game.life.progression.define_faith("Yeni Yol","aid").ok
	game.cult_created = true
	success = success and game.life.progression.define_faith("Yeni Yol","aid").ok
	success = success and not game.life.progression.define_faith("","aid").ok
	success = success and game.life.progression.faith().name=="Yeni Yol"
	success = success and game.life.state.restore(game.life.state.snapshot()).is_empty()
	game.free()
	if not success: push_error("progression validation")
	else: print("ProgressionTest PASS")
	quit(0 if success else 1)
