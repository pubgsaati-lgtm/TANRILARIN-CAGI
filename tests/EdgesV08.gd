extends SceneTree

const GAME = preload("res://scripts/Game.gd")
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)

func _run() -> void:
	var game = GAME.new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.voice_enabled = false
	var society = game.society
	# Established leader fixture: career unlock and teaching knowledge precede role delegation.
	game.life.career.rewards.grant()
	game.life.lessons.data().knowledge.faith = int(game.life.tuning.config.ranks.teacher)
	game._v07_action("cult_name",{"name":"Sınama Topluluğu"})
	game._v08_action("doctrine",{"values":["bilgi","baris","disiplin"]})
	var member = game.villagers[0]
	member.data["follower"] = true
	member.data["loyalty"] = 60
	member.data["doubt"] = 10
	for identifier in [0,1]:
		var person = game.villagers[identifier]
		person.position = game.player.position
		person.visible = true
		person.move_mode = "routine"
		game.life.state.data.known_people[str(person.data.uid)] = true
	game._v08_action("role",{"npc":0,"role":"katip"})
	game.books.append({"id":1,"title":"Kanıt","pages":["Bilgi ve merhamet herkese ulaşmalıdır."],"copies":1,"readers":[],"created_day":game.day})
	game.coins = 10
	game.day += 1
	society.daily(game.day)
	check(int(game.books[0]["copies"]) == 2 and game.coins == 9,"Scribe must exchange one coin for one copy")
	society.daily(game.day)
	check(int(game.books[0]["copies"]) == 2,"Daily roles must be idempotent")
	game._v08_action("promise",{"npc":1})
	var original_trust: int = game.villagers[1].data["trust"]
	game.day += 2
	society.daily(game.day)
	check(int(game.villagers[1].data["trust"]) < original_trust,"Broken promise must affect trust")
	member.data["doubt"] = 95
	for ignored in range(3):
		game.day += 1
		society.daily(game.day)
	check(not member.data["follower"] and int(member.data["dissent_stage"]) == 3,"Three warnings must cause departure")
	for resident in game.villagers:
		resident.data["inside"] = false
		resident.visible = true
		resident.position = game.player.position+Vector2(20+int(resident.data["id"])*4,0)
		resident.data["attack_target"] = -1
	var agent = game.villagers[2]
	var victim = game.villagers[3]
	agent.data["follower"] = true
	agent.data["loyalty"] = 95
	game._v07_order(2,3)
	game._v07_hurt_npc(victim,10,agent)
	game._v07_hurt_npc(victim,1000,agent)
	var fatal_report: bool = false
	for report in society.cases:
		if int(report["victim"]) == 3 and int(report["accused"]) == -2:
			fatal_report = bool(report["fatal"])
	check(fatal_report,"Assault report must upgrade to murder when ordered target dies")
	var bystander = game.villagers[4]
	bystander.data["attack_target"] = 5
	bystander.data["anger"] = 0
	game.respect = 80
	game.stamina = 100
	game.conflict.calm()
	check(int(bystander.data["attack_target"]) == -1,"Calm action must stop nearby brawl")
	var offender = game.villagers[5]
	var other = game.villagers[6]
	offender.data["attack_target"] = 6
	offender.go_to(other.position,"attack")
	other.data["attack_target"] = 5
	society.report_crime(other,5,false)
	game.day += 1
	society.daily(game.day)
	check(offender.move_mode != "attack" and int(other.data["attack_target"]) == -1,"Council must disengage both opponents")
	game.visitor = other
	other.go_to(game.player.position,"arriving")
	game.conflict.knockout(other)
	check(game.visitor == null,"Knockout must release visitor recruitment slot")
	game._save_game()
	var file: FileAccess = FileAccess.open(game.SAVE_PATH,FileAccess.READ)
	var legacy: Dictionary = JSON.parse_string(file.get_as_text())
	file.close()
	legacy.erase("v08")
	legacy.erase("conflict_v08")
	for record in legacy["villagers"]:
		for key in ["memories","memory_keys","family_id","role","dissent_stage","faction","influence","promise_due","promise_kept","down_until","combat_started"]:
			record.erase(key)
	file = FileAccess.open(game.SAVE_PATH,FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	game._load_game()
	check(game.society.doctrine.is_empty(),"Legacy save must reset doctrine")
	check(game.villagers[1].data["memories"].is_empty(),"Legacy save must not inherit current-session memories")
	check(game.villagers[0].data["role"] == "serbest","Legacy save must not inherit role")
	check(float(game.villagers[6].data.get("down_until",0.0)) == 0.0,"Legacy save must not retain knockout timer")
	game.queue_free()
	await process_frame
	print("V08 EDGES: %d failures" % failures.size())
	quit(0 if failures.is_empty() else 1)
