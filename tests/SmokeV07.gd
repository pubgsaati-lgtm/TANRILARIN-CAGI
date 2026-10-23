extends SceneTree
## Godot 4.7.1 V0.7 regression. Uses in-memory state; does NOT overwrite player saves.
const GAME = preload("res://scripts/Game.gd")
const V07_SOCIAL = preload("res://scripts/V07Social.gd")
const SACRED = preload("res://scripts/SacredLanguage.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var mentions: Array[Dictionary] = SACRED.scan("Allah Allah Allah merhamet merhamet.")
	var repetitions: int = 0
	for entry in mentions:
		if str(entry.get("key","")) == "allah":
			repetitions = int(entry.get("count",0))
	if repetitions < 3:
		_fail("Repeated keywords were not counted")
		return
	var beginner: Dictionary = {"id":2,"inside":false,"dead":false,"follower":false,
		"interest":25,"trust":10,"doubt":20,"hostility":0,"trait":"meraklı","job":"Çiftçi","sermons":0}
	var clear_chance: int = V07_SOCIAL.sermon_chance(beginner,1,0,15,0.0,0.0,0.1,"İlkbahar",11)
	var wet_chance: int = V07_SOCIAL.sermon_chance(beginner,1,0,15,0.9,0.0,0.5,"İlkbahar",11)
	if wet_chance >= clear_chance:
		_fail("Heavy rain did not reduce sermon attendance")
		return
	var game = GAME.new()
	root.add_child(game)
	await process_frame
	if game.villagers.size() != 10 or game.v07_hub == null or game.v07_home == null:
		_fail("V0.7 world, NPCs, book/cult/home UI not installed")
		return
	game._open_v07(0)
	if not game.v07_hub.visible:
		_fail("Book writing UI did not open")
		return
	game._close_v07()
	game.coins = 100
	game._v07_action("home_buy",{})
	game._v07_enter_home()
	game.v07_home.actor_position = Vector2(670,420)
	var inherited_book_count: int = game.books.size()
	var before_coins: int = game.coins
	game._v07_action("finish_book",{"title":"Hakikat Defteri","pages":["Allah merhamet ve adaleti öğütler. Allah bizi sorgulamaya çağırır. ".repeat(5)]})
	game._advance_time(60)
	if game.books.size() != inherited_book_count+1 or int(game.books[inherited_book_count]["copies"]) != 1:
		_fail("Handwritten book did not persist in library")
		return
	var id_value: int = int(game.books[inherited_book_count]["id"])
	game._v07_action("copy_book",{"book_id":id_value,"amount":2})
	game._advance_time(60)
	if int(game.books[inherited_book_count]["copies"]) != 3 or game.coins != before_coins-4:
		_fail("Automatic book copying and cost mismatch")
		return
	game._v07_home_action("exit",{})
	var book_npc = game.villagers[4]
	book_npc.data["book_inventory"] = [id_value]
	book_npc.data["reading_book"] = id_value
	book_npc.data["reading_due"] = game.day
	game._v07_book_hour(10)
	if not book_npc.data["read_books"].has(str(id_value)):
		_fail("NPC did not actually read assigned book")
		return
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
	game._v07_action("cult_name",{"name":"Küllerin Kardeşliği"})
	if not game.cult_created or game.cult_name != "Küllerin Kardeşliği":
		_fail("Cult name and founding failed")
		return
	game._v07_action("outfit",{"index":4})
	if game.player.get_node_or_null("CultRobe") == null:
		_fail("Founder's visible ritual clothing missing")
		return
	game._v07_action("home_buy",{})
	if not game.home_owned or game.home_model == null:
		_fail("Home purchase/construction marker missing")
		return
	game._v07_enter_home()
	if not game.inside_home or game.v07_home.call("snapshot").size() == 0:
		_fail("Decoratable indoor scene missing")
		return
	game.stamina = 20
	game._v07_home_action("sleep",{})
	if not game.life.panel.visible or game.life.panel.page != "sleep":
		_fail("Bed did not open sleep schedule")
		return
	if not game.life.sleeping.hours(8,false).ok:
		_fail("Confirmed eight-hour sleep failed")
		return
	if game.life.mystery_panel.opened: game.life.mystery_panel._leave()
	game.life.close()
	if game.stamina != 100:
		_fail("Sleeping did not replenish stamina")
		return
	game._v07_home_action("exit",{})
	var old_mana: int = game.mana
	game.life.knowledge.data().learned.append("legacy.0")
	game.life.state.data.known_people["karakuyu:3"] = true
	game._v07_spell(3,0)
	if game.mana != old_mana-15:
		_fail("Dream spell did not cost mana")
		return
	var follower = game.villagers[1]
	follower.data["follower"] = true
	follower.data["loyalty"] = 95
	game._v07_order(1,2)
	if int(follower.data.get("attack_target",-1)) != 2:
		_fail("Follower assassination mission did not assign real target")
		return
	game._v07_combat(0.5)
	game._v07_hurt_npc(game.villagers[2],1000,follower)
	if not bool(game.villagers[2].data["dead"]) or game.villagers[2].visible:
		_fail("Fatal violence did not mark NPC dead")
		return
	var save_blob: Dictionary = game._v07_snapshot()
	if not bool(save_blob["home_owned"]) or save_blob["books"].size() != inherited_book_count+1:
		_fail("V0.7 properties/books absent from save snapshot")
		return
	print("V0.7 SMOKE PASS: sermon turnout, repetition, book writing/copying/reading, cult, robes, home, sleep, spell, live target and death")
	quit(0)

func _fail(message: String) -> void:
	push_error("V0.7 SMOKE FAIL: "+message)
	quit(1)
