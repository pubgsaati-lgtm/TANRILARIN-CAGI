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
	var life = game.life
	check(life.get("escort")!=null,"escort module")
	if life.get("escort")!=null:
		var person = game.villagers[0]
		life.state.data.known_people[str(person.data.uid)] = true
		person.data.merge({"follower":true,"loyalty":80,"employment":"unemployed","age":26,"life_hunger":0,"life_statuses":{}},true)
		person.visible = true
		person.position = game.player.position
		person.move_mode = "routine"
		check(life.escort.invite(0).ok,"voluntary follower accepts")
		life.escort.tick()
		check(person.move_mode=="life_escort","NPC actually follows")
		check(int(person.data.attack_target)==-1,"escort is not attack order")
		game._v07_followers_defend(game.villagers[1])
		check(int(person.data.attack_target)==-1,"escort does not automatically attack an aggressor")
		person.data.attack_target = -1
		check(life.escort.command("wait").ok,"wait group")
		check(person.data.escort_mode=="wait","wait persisted")
		game._save_game()
		person.data.erase("escort_mode")
		game._load_game()
		person = game.villagers[0]
		check(person.data.get("escort_mode","")=="wait","escort save roundtrip")
		person.data.life_hunger = 95
		life.escort.tick()
		check(not life.escort.reserved(person.data),"hungry NPC can leave")
		person.data.age = 12
		person.data.life_hunger = 0
		person.position = game.player.position
		person.visible = true
		check(not life.escort.invite(0).ok,"children cannot escort")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("EscortTest PASS")
	quit(0 if failures.is_empty() else 1)
