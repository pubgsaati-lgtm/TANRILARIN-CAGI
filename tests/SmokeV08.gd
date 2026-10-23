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
	if not game.has_method("_v08_action"):
		check(false, "V08 playable systems missing")
		game.queue_free()
		await process_frame
		quit(1)
		return
	var society = game.society
	# Founding now follows accepting an eligible imam appointment.
	game.life.lessons.data().knowledge.faith = 30
	game.life.lessons.data().taught = 3
	game.respect = 50
	var official_id: int = game.life.career.official()
	var official = game.life.requests.npc(official_id)
	official.position = game.player.position
	official.visible = true
	official.data.inside = false
	official.move_mode = "routine"
	game.life.state.data.known_people[str(official.data.uid)] = true
	var appointment: Dictionary = game.life.career.accept(official_id)
	assert(appointment.ok, str(appointment.reason))
	game._v07_action("cult_name", {"name":"Karakuyu Kardeşliği"})
	game._v08_action("doctrine", {"values":["paylasim","bilgi","baris"]})
	check(society.doctrine.size() == 3, "Three doctrines must persist")
	game._v08_action("doctrine", {"values":["baris","baris","baris"]})
	check(society.doctrine.size() == 3 and society.doctrine.has("bilgi"), "Invalid doctrines must not replace selection")
	var npc = game.villagers[0]
	var family = game.villagers[1]
	var original_trust: int = family.data["trust"]
	society.remember(npc, "help", "Bana yardım etti", 8, "help:12")
	society.remember(npc, "help", "Bana yardım etti", 8, "help:12")
	check(npc.data["memories"].size() == 1, "Same event must not duplicate memories")
	check(int(family.data["trust"]) > original_trust, "Family must react to help")
	npc.data["follower"] = true
	npc.data["loyalty"] = 65
	npc.position = game.player.position
	npc.visible = true
	npc.move_mode = "routine"
	game.life.state.data.known_people[str(npc.data.uid)] = true
	game._v08_action("role", {"npc":0,"role":"vaiz"})
	check(npc.data["role"] == "vaiz", "Role must be assigned")
	var before_influence: int = game.influence
	game.day += 1
	society.daily(game.day)
	check(game.influence > before_influence, "Preacher must produce influence")
	npc.data["doubt"] = 90
	npc.data["loyalty"] = 20
	game.day += 1
	society.daily(game.day)
	check(int(npc.data["dissent_stage"]) == 1, "Dissent must start with warning")
	game.day += 1
	society.daily(game.day)
	check(int(npc.data["dissent_stage"]) == 2, "Dissent must form faction before departure")
	game.coins = 100
	game._v08_action("reconcile", {"npc":0})
	check(int(npc.data["dissent_stage"]) == 0, "Reconciliation must resolve warning")
	game._v08_action("quest", {"choice":"investigate"})
	game.day += 1
	society.daily(game.day)
	check(int(society.quest["stage"]) == 1, "Investigation must await finding")
	game._v08_action("quest", {"choice":"evidence"})
	game._v08_action("quest", {"choice":"repair"})
	game.day += 1
	society.daily(game.day)
	check(int(society.quest["stage"]) == 4, "Well chain must reach consequence")
	var snapshot: Dictionary = society.snapshot()
	society.restore({})
	society.restore(JSON.parse_string(JSON.stringify(snapshot)))
	check(int(society.quest["stage"]) == 4 and society.doctrine.size() == 3, "JSON roundtrip must restore V08 state")
	for resident in game.villagers:
		resident.data["inside"] = false
		resident.visible = true
		resident.position = Vector2(200,200)
		resident.data["attack_target"] = -1
	var enemy = game.villagers[2]
	enemy.position = game.player.position + Vector2(20,0)
	enemy.data["attack_target"] = -2
	game.stamina = 100
	game.conflict.block()
	var hp_before: int = game.player_hp
	game._v07_hurt_player(20,enemy)
	check(game.player_hp > hp_before-20, "Block must mitigate damage")
	enemy.data["hp"] = 5
	game._v07_hurt_npc(enemy,15,null)
	check(not bool(enemy.data["dead"]) and int(enemy.data["hp"]) == 1, "Punches must knock out rather than kill")
	check(int(enemy.data["attack_target"]) == -1, "Knockout must stop retaliation")
	game.conflict.tick(21.0)
	check(int(enemy.data["hp"]) >= 20, "Knocked-out NPC must recover")
	var witness = game.villagers[3]
	witness.position = enemy.position + Vector2(12,0)
	society.report_crime(enemy,-2,false)
	check(not society.cases.is_empty(), "Witnessed violence must open case")
	game.day += 1
	society.daily(game.day)
	check(society.ban_until > game.day, "Conviction must cause temporary preaching ban")
	game._open_v08()
	check(game.v08_panel.visible, "V08 management must be accessible")
	game._v08_action("close",{})
	game._save_game()
	society.doctrine.clear()
	game._load_game()
	check(society.doctrine.size() == 3, "Actual save/load must preserve doctrine")
	check(game.villagers[0].data["memories"].size() > 0, "Actual save/load must preserve memories")
	game.queue_free()
	await process_frame
	print("V08 SMOKE: %d failures" % failures.size())
	quit(0 if failures.is_empty() else 1)
