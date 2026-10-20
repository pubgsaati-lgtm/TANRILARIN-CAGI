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
	var life = game.life
	check(life.get("storage") != null,"storage module exists")
	if life.get("storage") != null:
		game.home_owned = true
		var home: Dictionary = life.state.data.properties["karakuyu.founder_home"]
		home.owners = [-1]
		home.built = true
		game._v07_enter_home()
		life.storage.initialize()
		check(life.state.data.depots.has(life.home_id),"house depot initialized")
		life.state.data.depots[life.home_id]["wood"] = 2000000
		game.wood = 10
		check(life.economy.transfer(life.home_id,"wood",10,true).ok,"deposit exceeds old capacity")
		check(game.wood == 0,"deposit debits bag")
		check(int(life.state.data.depots[life.home_id].wood) == 2000010,"no clamping or creation")
		check(not life.economy.transfer(life.home_id,"wood",-1,true).ok,"negative transfer rejected")
		check(not life.economy.transfer(life.home_id,"wood",1.5,true).ok,"fraction transfer rejected")
		check(life.storage.consume({"wood":15},life.home_id).ok,"workshop consumes depot")
		check(int(life.state.data.depots[life.home_id].wood) == 1999995,"consumption exact")
		game.stone = 15000
		check(life.economy.transfer(life.home_id,"stone",15000,true).ok,"building stone uses real stock")
		check(game.stone == 0,"building stone debited")
		check(not life.economy.transfer(life.home_id,"mana",1,true).ok,"mana cannot be stored")
		var donor = game.villagers[1]
		donor.data.trust = 85
		donor.data.personal_stock = {"food.bread":2}
		check(life.storage.has_method("gift"),"real NPC stock gifts")
		if life.storage.has_method("gift"):
			game._v07_home_action("exit",{})
			donor.visible = true
			donor.position = game.player.position
			donor.move_mode = "routine"
			var bread: int = life.economy.count("food.bread")
			check(life.storage.gift(1,"food.bread").ok,"accept offered gift")
			check(int(donor.data.personal_stock["food.bread"]) == 1,"gift debits NPC stock")
			check(life.economy.count("food.bread")==bread+1,"gift credits player once")
			check(not life.storage.gift(1,"food.bread").ok,"gift cooldown")
			game._v07_enter_home()
		var before: Dictionary = life.state.data.depots[life.home_id].duplicate(true)
		check(not life.storage.consume({"wood":1,"stone":999999},life.home_id).ok,"missing second ingredient rejects")
		check(before == life.state.data.depots[life.home_id],"failed batch atomic")
		var validator = load("res://scripts/life/LifeState.gd").new()
		check(validator.restore(life.state.snapshot()).is_empty(),"large storage saves")
		var malformed: Dictionary = life.state.snapshot()
		malformed.depots[life.home_id].wood = -1
		check(not validator.restore(malformed).is_empty(),"invalid storage rejected")
		home.owners = [0]
		check(not life.economy.transfer(life.home_id,"wood",1,false).ok,"title loss removes storage access")
		home.owners = [-1]
		game._save_game()
		life.state.data.depots[life.home_id].wood = 0
		game._load_game()
		check(int(life.state.data.depots["karakuyu.founder_home"].wood) == 1999995,"large storage roundtrip")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("HomeStorageTest PASS")
	quit(0 if failures.is_empty() else 1)
