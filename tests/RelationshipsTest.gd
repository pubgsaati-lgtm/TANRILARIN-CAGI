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
	check(game.life.get("relationships")!=null,"relationship module")
	if game.life.get("relationships")!=null:
		var service = game.life.relationships
		var person = game.villagers[0]
		game.life.state.data.known_people[str(person.data.uid)] = true
		person.visible = true
		person.position = game.player.position+Vector2(10,0)
		person.data.age = 17
		person.data.trust = 100
		person.data.romance_interest = true
		check(not service.propose(0).ok,"minors excluded")
		person.data.age = 26
		person.data.romance_interest = false
		check(not service.propose(0).ok,"trust alone does not imply consent")
		person.data.romance_interest = true
		check(not service.propose(0).ok,"rejection cooldown persists")
		person.data.erase("romance_retry_at")
		person.data.hostility = 0
		check(service.propose(0).ok,"mutual adult relationship")
		check(person.data.partner_uid=="player","stable partner identity")
		check(not service.propose(0).ok,"cannot duplicate partnership")
		game._save_game()
		game._load_game()
		check(game.villagers[0].data.partner_uid=="player","relationship persists")
		check(service.separate().ok,"player can leave")
		check(not game.villagers[0].data.has("partner_uid"),"separation clears both ends")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("RelationshipsTest PASS")
	quit(0 if failures.is_empty() else 1)
