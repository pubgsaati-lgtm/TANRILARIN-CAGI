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
	for person in game.villagers: person.set_process(false)
	var life = game.life
	game.minute = 600
	for entry in [[3,"tailor",3],[6,"carpenter",3],[5,"herbalist",2]]:
		var identifier: String = "karakuyu.business_"+str(entry[0])
		check(life.state.data.businesses.has(identifier),"new game has actual "+str(entry[1])+" workplace")
		if not life.state.data.businesses.has(identifier): continue
		var shop: Dictionary = life.state.data.businesses[identifier]
		var owner = game.villagers[int(entry[0])]
		var at: Vector2 = Vector2(shop.definition.x,shop.definition.y)
		check(not game.world.find_route(Vector2(1250,900),at).is_empty(),"safe path reaches "+str(entry[1])+" door")
		check(int(owner.data.money)<3+(int(entry[0])*13)%45,"opening and stock consume existing owner money")
		check(int(life.workplace_staff.data().shops[identifier].capacity)==int(entry[2]),"staff positions remain separate from owner")
		owner.data.life_statuses.clear()
		owner.data.inside = false
		owner.position = at
		owner.move_mode = "work"
		game.player.position = at
		check(life.visits.enter(identifier).ok,"physical "+str(entry[1])+" door enters")
		life.visits.close()
	var prior: Dictionary = life.state.snapshot()
	game._save_game()
	game._load_game()
	check(life.state.data.businesses==JSON.parse_string(JSON.stringify(prior.businesses)),"native workplaces survive actual save and load unchanged")
	life.visits.configure_region()
	check(life.state.data.businesses==JSON.parse_string(JSON.stringify(prior.businesses)),"region refresh does not seed new ownership")
	check(load("res://scripts/life/LifeState.gd").new().restore(life.state.snapshot()).is_empty(),"seed businesses save validates")
	game.free()
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("PASS NativeWorkplacesTest")
	quit(0 if failures.is_empty() else 1)
