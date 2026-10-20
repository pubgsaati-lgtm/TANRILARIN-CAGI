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
	var person = game.villagers[0]
	var dialogue = game.life.personality
	person.data.community_memories = [{"key":"aid_old","text":"Yardım etti.","at":0}]
	person.data.life_statuses = {"illness":{"started_at":12}}
	person.data.life_hunger = 80
	person.data.money = 50
	check(dialogue.topic(person.data).begins_with("illness:"),"current illness must outrank past aid")
	check("ağrı" in dialogue.greeting(person.data),"illness must be spoken despite old aid")
	person.data.life_statuses.clear()
	check(dialogue.topic(person.data)=="hunger","current hunger must outrank past aid")
	check("yemek" in dialogue.greeting(person.data),"hunger must be spoken despite old aid")
	person.data.life_hunger = 0
	person.data.community_memories.clear()
	check(str(person.data.job) in dialogue.greeting(person.data),"first greeting includes actual profession")
	game.life.state.data.known_people[str(person.data.uid)] = true
	person.data.trust = 85
	check("kaygı" in dialogue.greeting(person.data),"trusted acquaintances share personal worries")
	person.data.trust = 30
	person.data.community_memories = [{"key":"funeral:local","text":"Komşum için mezarlıkta vedalaştım.","at":12}]
	check("Komşum için mezarlıkta vedalaştım." in dialogue.greeting(person.data),"local events come from personal memories")
	person.data.community_memories.clear()
	check(not "Komşum" in dialogue.greeting(person.data),"unwitnessed events are not invented")
	person.position = game.player.position
	person.visible = true
	person.data.inside = false
	person.move_mode = "work"
	var reply: Dictionary = dialogue.converse(int(person.data.id),"listen")
	check(reply.ok and "iş" in str(reply.reason),"working citizen gives a brief work-aware reply")
	var trust: int = person.data.trust
	var repeated: Dictionary = dialogue.converse(int(person.data.id),"listen")
	check(not repeated.ok and person.data.trust==trust,"repeated questions cannot farm trust")
	game.life.powers.data().cooldowns.erase("conversation_wait:"+str(person.data.uid))
	check(not dialogue.converse(int(person.data.id),"listen").ok and person.data.trust==trust,"same topic stays unrewarded after wait expires")
	person.data.life_statuses = {"illness":{"started_at":99}}
	check(dialogue.converse(int(person.data.id),"listen").ok,"a genuinely new need can be discussed")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("ContextDialogueTest PASS")
	quit(0 if failures.is_empty() else 1)
