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
	check(game.life.get("personality")!=null,"personality service")
	if game.life.get("personality")!=null:
		var person = game.villagers[0]
		person.position = game.player.position
		person.visible = true
		person.data.inside = false
		person.move_mode = "routine"
		person.data.life_statuses.clear()
		person.data.money = 0
		var initial: String = game.life.personality.greeting(person.data)
		game.life.community.remember(person.data,"quest_failed:example","Yardım sözü tutulmadı.",-2)
		check(game.life.personality.greeting(person.data)!=initial,"broken promise changes greeting")
		var trust: int = person.data.trust
		check(game.life.personality.converse(0,"listen").ok,"contextual conversation")
		check(not game.life.personality.converse(0,"listen").ok,"repeat rejected")
		check(person.data.trust<=trust+1,"broken promise not erased by free chat")
		check(game.life.personality.reluctant(person.data),"broken promise affects behavior")
		game.life.community.remember(person.data,"quest:repaired","Verdiği sözü tuttu.",3)
		check(not game.life.personality.reluctant(person.data),"later kept promise restores willingness")
		game.story_step = 0
		game.met_residents.clear()
		game.life.quick.person(0)
		check(game.life.requests.introduce(0).ok,"explicit introduction")
		check(0 in game.met_residents,"quick conversation preserves introduction story")
		var bond: int = person.data.get("social_bond",0)
		game.life.quick.person(0)
		check(person.data.get("social_bond",0)==bond,"reopening cannot farm introduction bond")
		game._hud_action("book")
		check(not game.v07_hub.visible and game.life.quick.visible,"quick conversation blocks competing HUD menus")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("PersonalityTest PASS")
	quit(0 if failures.is_empty() else 1)
