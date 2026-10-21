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
	check(game.life.get("stories")!=null,"story service exists")
	if game.life.get("stories")!=null:
		var person = game.villagers[0]
		game.life.state.data.known_people[str(person.data.uid)] = true
		person.data.money = 0
		person.position = game.player.position
		person.visible = true
		person.data.inside = false
		person.move_mode = "routine"
		game.coins = 100
		check(game.life.stories.accept(0,"aid").ok,"accept real need")
		check(not game.life.stories.accept(0,"aid").ok,"no duplicate active quest")
		check(not game.life.stories.claim(0,"aid").ok,"no reward before objective")
		check(game.life.requests.aid(0,"coins",5).ok,"actual aid")
		check(game.life.stories.claim(0,"aid").ok,"objective recorded by action")
		check(not game.life.stories.claim(0,"aid").ok,"reward cannot repeat")
		var saved: Dictionary = game.life.state.snapshot()
		check(game.life.state.restore(saved).is_empty(),"story ledger save roundtrip")
		check(not game.life.stories.claim(0,"aid").ok,"reload does not repeat reward")
		person.data.hostility = 70
		person.data.trust = 60
		check(game.life.stories.accept(0,"mediate").ok,"accept social conflict")
		check(game.life.stories.mediate(0).ok,"face to face mediation")
		check(person.data.hostility==60,"mediation changes actual conflict stat")
		check(game.life.stories.claim(0,"mediate").ok,"conflict quest has consequence")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("WorldStoriesTest PASS")
	quit(0 if failures.is_empty() else 1)
