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
	if not game.has_method("_omen_action"):
		check(false,"Prophecy and ritual integration missing")
		game.queue_free()
		await process_frame
		quit(1)
		return
	var omens = game.omens
	game.climate.rain = 0.0
	game.climate.snowfall = 0.0
	omens.proclaim("rain",3)
	check(omens.prophecy.get("status") == "pending","Rain prophecy must be announced")
	var deadline: float = omens.prophecy["deadline"]
	var fame_before: int = game.fame
	game.climate.rain = 0.7
	omens.advance(deadline)
	check(omens.prophecy["status"] == "fulfilled" and game.fame > fame_before,"Rain at deadline must fulfill prophecy")
	omens.advance(deadline+1)
	check(game.fame == fame_before+5,"Prophecy reward must happen only once")
	omens.restore({})
	game.climate.rain = 0.0
	omens.proclaim("rain",1)
	omens.advance(float(omens.prophecy["deadline"])+1)
	check(omens.prophecy["status"] == "explanation","Failed prophecy must require explanation")
	omens.explain("admit")
	check(omens.prophecy["status"] == "resolved","Explanation must resolve failed prophecy")
	var respect_after: int = game.respect
	omens.explain("admit")
	check(game.respect == respect_after,"Explanation cannot be farmed")
	omens.restore({})
	game.coins = 40
	game.meeting_built = true
	var participant = game.villagers[0]
	participant.data["follower"] = true
	participant.data["loyalty"] = 70
	participant.data["inside"] = false
	participant.visible = true
	var old_coins: int = game.coins
	omens.schedule("meeting",9,"coins",[0,0])
	check(omens.ritual.is_empty() and game.coins == old_coins,"Duplicate participants must be rejected without cost")
	omens.schedule("meeting",9,"coins",[0])
	check(omens.ritual.get("status") == "scheduled" and game.coins == old_coins-5,"Ritual must reserve offering once")
	var due: float = omens.ritual["due"]
	game.player.position = omens.site("meeting")
	participant.position = game.player.position+Vector2(20,0)
	omens.advance(due)
	check(omens.ritual["status"] == "performing","Present participants must start ceremony")
	var summer_chance: int = omens.chance("forest",22,"mana",2,"Yaz",0.0,0.0)
	var winter_chance: int = omens.chance("forest",22,"mana",2,"Kış",0.0,0.0)
	check(summer_chance > winter_chance,"Season must change ritual outcome chance")
	omens.advance(due+20)
	check(omens.ritual["status"] in ["succeeded","failed"],"Ceremony must reach a terminal outcome")
	check(participant.move_mode != "ritual","Ceremony must release participants")
	var frozen: Dictionary = omens.snapshot()
	omens.restore(JSON.parse_string(JSON.stringify(frozen)))
	check(omens.ritual["status"] == frozen["ritual"]["status"],"Ritual JSON roundtrip must preserve result")
	omens.restore({})
	game.climate.rain = 0.0
	omens.proclaim("rain",3)
	game._save_game()
	omens.restore({})
	game._load_game()
	check(omens.prophecy.get("status") == "pending","Real save/load must preserve prophecy")
	game._open_v08()
	check(game.v08_panel.omen_view != null,"Playable management tab must exist")
	game._v08_action("close",{})
	omens.restore({})
	game.day = 100
	game.minute = 497.0
	game.weather = "Açık"
	game.climate.initialize(game.day,game._season(),game.weather)
	omens.proclaim("snow",1)
	var expected_end: float = game._absolute_minutes()+1440.0
	game._advance_time(1440.0)
	check(is_equal_approx(game._absolute_minutes(),expected_end),"Time skip must preserve exact clock")
	check(omens.prophecy.get("status") == "explanation","Non-hour deadline must resolve during time skip")
	game.climate.snowfall = 0.8
	omens.advance(expected_end+1)
	check(omens.prophecy.get("status") == "explanation","Late weather must not fulfill expired prophecy")
	omens.restore({})
	game.meeting_built = true
	game.coins = 50
	participant = game.villagers[0]
	participant.data["follower"] = true
	participant.data["loyalty"] = 70
	participant.data["inside"] = false
	participant.visible = true
	game.player.position = omens.site("meeting")
	participant.position = game.player.position
	omens.schedule("meeting",9,"coins",[0])
	due = float(omens.ritual["due"])
	omens.advance(due)
	var running: Dictionary = JSON.parse_string(JSON.stringify(omens.snapshot()))
	omens.restore(running)
	check(omens.reserved(participant),"In-progress save must restore participant reservation")
	game.player.position = Vector2.ZERO
	omens.advance(due+1)
	check(omens.ritual["status"] == "failed" and not omens.reserved(participant),"Leaving must fail ceremony and free participants")
	check(game.coins == 45,"Failed ceremony must not refund or double-charge offering")
	omens.restore({})
	game.minute = 22.0*60.0+59.0
	game.speed_multiplier = 12.0
	participant.data["inside"] = false
	participant.visible = true
	participant.position = Vector2(1000,1000)
	omens.schedule("meeting",0,"coins",[0])
	game._advance_time(1.0)
	check(omens.reserved(participant) and not participant.data["inside"],"Night acceleration must not teleport reserved participants home")
	game.queue_free()
	await process_frame
	print("OMENS: %d failures" % failures.size())
	quit(0 if failures.is_empty() else 1)
