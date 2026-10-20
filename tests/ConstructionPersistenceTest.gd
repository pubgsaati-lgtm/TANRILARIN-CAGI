extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(value: bool, caption: String) -> void:
	if not value: failures.append(caption)
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var life = game.life
	life.community.enable()
	game.coins = 100
	game.wood = 20
	game.stone = 10
	var plot := "karakuyu.plot"
	check(life.construction.start(plot,-1).ok,"start")
	check(life.construction.deliver(plot).ok,"supply")
	life.construction.advance(life.state.now()+360)
	var state = load("res://scripts/life/LifeState.gd").new()
	check(state.restore(life.state.snapshot()).is_empty(),"partial construction serializable")
	var saved: Dictionary = life.state.snapshot()
	life.construction.advance(life.state.now()+360)
	check(saved == life.state.snapshot(),"repeated timestamp no extra stage or wage")
	var wood_before: int = game.wood
	check(not life.construction.deliver(plot).ok and game.wood==wood_before,"no excess delivery after paid stage")
	var bad: Dictionary = saved.duplicate(true)
	bad.properties[plot].construction.stage = -1
	check(not state.restore(bad).is_empty(),"invalid stage refused")
	check(state.snapshot()==saved,"invalid load non-destructive")
	game._save_game()
	life.state.data.properties[plot].construction.stage = 3
	game._load_game()
	check(int(life.state.data.properties[plot].construction.stage)==1,"load restores exact stage")
	game.free()
	for caption in failures: push_error(caption)
	if failures.is_empty(): print("ConstructionPersistenceTest PASS")
	quit(0 if failures.is_empty() else 1)
