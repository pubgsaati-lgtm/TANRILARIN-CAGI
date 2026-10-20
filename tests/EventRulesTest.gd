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
	check(life.get("events")!=null,"event engine exists")
	if life.get("events")!=null:
		var rules := {"schema_version":1,"rules":{"test":{"event":"aid","minimum_trust":0,"minimum_age":18,"follower_only":false,"cooldown":60,"effects":{"trust":3,"fear":0,"hostility":0,"ilahi":2,"cinni":0},"message":"Yardımı unutmadım."}}}
		check(life.events.install(rules),"valid rules accepted")
		var person: Dictionary = game.villagers[0].data
		person.trust = 20
		person.age = 26
		life.events.dispatch("aid",str(person.uid),"test-1")
		check(person.trust==23,"NPC effect applied")
		check(life.powers.value("ilahi")==2,"power effect applied")
		life.events.dispatch("aid",str(person.uid),"test-1")
		life.events.dispatch("aid",str(person.uid),"test-2")
		check(person.trust==23,"receipt and cooldown suppress duplicates")
		var snapshot: Dictionary = life.state.data.duplicate(true)
		life.state.data = snapshot
		life.events.dispatch("aid",str(person.uid),"test-1")
		check(person.trust==23,"save reload does not replay")
		rules.rules.test.effects.coins = 100
		check(not life.events.install(rules),"unsupported effects rejected")
		check(not life.events.config.rules.test.effects.has("coins"),"invalid edit preserves rules")
		var many := {"schema_version":1,"rules":{}}
		for index in range(1000):
			many.rules["sample_"+str(index)] = {"event":"aid","minimum_trust":100,"minimum_age":18,"follower_only":false,"cooldown":1440,"effects":{"trust":1},"message":""}
		check(life.events.install(many),"1000 distinct definitions load")
		life.events.dispatch("aid",str(person.uid),"load-test")
		check(person.trust==23,"1000 unmet conditions do not alter NPC")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("EventRulesTest PASS")
	quit(0 if failures.is_empty() else 1)
