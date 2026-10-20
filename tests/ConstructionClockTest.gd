extends SceneTree
func _initialize() -> void: call_deferred("run")
func simulate(chunk: int) -> Dictionary:
	seed(456)
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	game.set_process(false)
	await process_frame
	game.day = 12
	game.minute = 487
	game.coins = 100
	game.wood = 10
	game.stone = 5
	game.life.community.enable()
	game.life.construction.start("karakuyu.plot",-1)
	game.life.construction.deliver("karakuyu.plot")
	for iteration in range(720/chunk): game._advance_time(chunk)
	var result: Dictionary = game.life.state.data.properties["karakuyu.plot"].construction.duplicate(true)
	game.free()
	return result
func run() -> void:
	var bulk: Dictionary = await simulate(720)
	var small: Dictionary = await simulate(5)
	var success := bulk==small
	if success: print("ConstructionClockTest PASS")
	else: push_error("Non-hour construction deadline mismatch: "+str(bulk)+" / "+str(small))
	quit(0 if success else 1)
