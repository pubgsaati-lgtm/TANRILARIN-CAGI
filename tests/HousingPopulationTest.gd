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
	check(game.life.get("housing") != null,"housing service exists")
	if game.life.get("housing") != null:
		var life = game.life
		life.community.enable()
		game.coins = 200
		check(life.housing.expand().ok,"district unlock")
		check(not life.housing.expand().ok,"no duplicate district")
		var visitor: String = life.population.invite("Terzi").id
		check(not life.population.admit(visitor,"karakuyu.plot").ok,"unbuilt property cannot house NPC")
		var property: Dictionary = life.state.data.properties["karakuyu.spare"]
		property.residents.clear()
		property.for_rent = false
		check(not life.population.admit(visitor,"karakuyu.spare").ok,"owner must offer home for rent")
		property.for_rent = true
		check(life.population.admit(visitor,"karakuyu.spare").ok,"visitor rents vacant home")
		check(game.villagers.size() == 11,"resident actually spawned")
		check(not life.population.admit(visitor,"karakuyu.spare").ok,"visitor admitted once")
		game._save_game()
		game._load_game()
		check(game.villagers.size() == 11,"new population survives load")
		check(game.villagers[10].data.residence == "karakuyu.spare","rented residence retained")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("HousingPopulationTest PASS")
	quit(0 if failures.is_empty() else 1)
