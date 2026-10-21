extends SceneTree

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(value: bool, message: String) -> void:
	if not value: failures.append(message)

func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	if game.get("life") == null:
		push_error("LifeSystem missing")
		game.free()
		quit(1)
		return
	var life = game.life
	life.knowledge.data().learned.append_array(["spell.heal","spell.fire"])
	life.state.data.known_people["karakuyu:0"] = true
	var visits = game.life.visits
	var door: Dictionary = visits.shop_door("karakuyu.butcher")
	var owner = visits.resident(door)
	game.minute = 600
	owner.data.inside = false
	owner.visible = true
	owner.move_mode = "work"
	owner.position = visits.door_point(door)
	game.player.position = owner.position
	check(visits.enter("karakuyu.butcher").ok,"enter staffed shop")
	visits.room.actor_position = Vector2(640,445)
	game.coins = 16
	check(life.economy.buy("karakuyu.butcher","food.raw_meat",2).ok,"buy")
	check(game.coins == 12 and life.economy.count("food.raw_meat") == 2,"balances")
	check(not life.economy.buy("karakuyu.butcher","food.raw_meat",-2).ok,"negative")
	check(not life.economy.buy("karakuyu.butcher","food.raw_meat",1.5).ok,"fraction")
	visits.close()
	game.player.position = Vector2.ZERO
	check(not life.economy.buy("karakuyu.butcher","food.raw_meat",1).ok,"distance")
	game._v07_install_home()
	game._v07_enter_home()
	check(life.economy.transfer("karakuyu.founder_home","food.raw_meat",1,true).ok,"store")
	check(life.economy.transfer("karakuyu.founder_home","food.raw_meat",1,false).ok,"retrieve")
	game.fire_lit = true
	var before: float = game._absolute_minutes()
	check(life.needs.cook("recipe.cooked_meat","karakuyu.founder_home").ok,"cook")
	check(is_equal_approx(game._absolute_minutes()-before,30),"cooking time")
	check(life.economy.count("food.cooked_meat") == 1,"cooked output")
	life.state.data.needs.player.hunger = 40.0
	check(life.needs.consume("food.cooked_meat").ok,"eat")
	check(life.state.data.needs.player.hunger == 10.0,"food effect")
	game._v07_home_action("exit",{})
	var npc = game.villagers[0]
	game.player.position = npc.position
	npc.data.money = 3
	game.coins = 10
	check(life.requests.describe(0).money == 7,"request amount")
	check(life.requests.aid(0,"coins",2).ok,"aid")
	check(life.requests.describe(0).money == 5 and game.coins == 8,"partial aid")
	check(life.calls.match_calls("ŞİFA İSTEYEN GELSİN").has("call.heal"),"Turkish matching")
	check(life.calls.match_calls("şifa isteyen gelmesin").is_empty(),"negation")
	check(life.calls.match_calls('"Şifa isteyen gelsin" dedi').is_empty(),"quote")
	game.omens.rules.set_amount("core.herb",4)
	game.mana = 100
	check(life.effects.cast("spell.heal",{"npc":0},true).ok,"heal")
	check(not life.requests.has_status(npc.data,"illness"),"healed status")
	check(not life.effects.cast("spell.fire",{"property":"karakuyu.home_0"},false).ok,"fire confirmation")
	game.player.position = Vector2(1250,1500)
	game._save_game()
	check(FileAccess.file_exists(game.SAVE_PATH),"actual save file exists")
	check(life.regions.travel("sile").ok,"travel")
	check(game.villagers.size() == 6,"second population")
	check(game.villagers[0].data.uid == "sile:0","stable identity")
	game.player.position = Vector2(1250,1500)
	check(life.regions.travel("karakuyu").ok,"return")
	check(game.villagers[0].data.money >= 5,"NPC state preserved")
	game.omens.rules.set_amount("food.raw_meat",0)
	game._load_game()
	check(life.economy.count("food.raw_meat") == 1,"inventory persisted")
	check(game.life_state.data.region_id == "karakuyu","region restored")
	game.free()
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("LivingWorldTest PASS")
	quit(0 if failures.is_empty() else 1)
