extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(value: bool, message: String) -> void:
	if not value: failures.append(message)
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	check(game.life.get("journey")!=null,"overworld journey exists")
	if game.life.get("journey")!=null:
		check(not game.life.journey.begin().ok,"must reach village gate")
		game.player.position = Vector2(1250,1500)
		check(game.life.journey.begin().ok,"enter playable overworld")
		check(not game.life.journey.arrive("sile").ok,"cannot teleport to distant destination")
		for index in range(6): game.life.journey.step(Vector2.RIGHT,0.1)
		var saved_x: float = game.life.journey.data().x
		game._save_game()
		game.life.journey.data().x = 900.0
		game._load_game()
		check(game.life.journey.data().active and is_equal_approx(game.life.journey.data().x,saved_x),"disk save resumes walking position")
		game.life.journey.data().x = 3300.0
		game.life.journey.data().y = 900.0
		check(game.life.journey.arrive("sile").ok,"physically reaching village loads it")
		check(game.life.state.data.region_id=="sile","actual destination scene")
		check(not game.life.journey.data().active,"journey closed after arrival")
		check(game.life.state.restore(game.life.state.snapshot()).is_empty(),"journey save validates")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("JourneyTest PASS")
	quit(0 if failures.is_empty() else 1)
