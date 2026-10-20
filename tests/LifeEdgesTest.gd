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
	var needs: Dictionary = life.state.data.needs.player
	var start: float = life.state.now()
	life.needs.advance(start,start+60)
	check(is_equal_approx(needs.hunger,2) and is_equal_approx(needs.thirst,3),"needs exact rates")
	life.needs.advance(start,start+60)
	check(is_equal_approx(needs.hunger,2),"needs idempotent")
	var visits = life.visits
	var door: Dictionary = visits.shop_door("karakuyu.butcher")
	var owner = visits.resident(door)
	game.minute = 600
	owner.data.inside = false
	owner.visible = true
	owner.move_mode = "work"
	owner.position = visits.door_point(door)
	game.player.position = owner.position
	check(visits.enter("karakuyu.butcher").ok,"enter staffed shop")
	visits.room.actor_position = Vector2(640,375)
	game.coins = 0
	var stock: int = life.state.data.shops["karakuyu.butcher"].stock["food.raw_meat"]
	check(not life.economy.buy("karakuyu.butcher","food.raw_meat",2).ok,"insufficient coins")
	check(life.state.data.shops["karakuyu.butcher"].stock["food.raw_meat"] == stock,"failed buy atomic")
	check(not life.economy.buy("karakuyu.butcher","food.raw_meat",NAN).ok,"NaN amount")
	game.coins = 100
	life.economy.buy("karakuyu.butcher","food.raw_meat",1)
	life.economy.restock(game.day)
	check(life.state.data.shops["karakuyu.butcher"].stock["food.raw_meat"] == stock-1,"restock once per day")
	visits.close()
	game._save_game()
	var saved: Dictionary = game.SAVE_STORE.read(game.SAVE_PATH)
	saved.omens.content.inventory["removed.food"] = 4
	check(game.SAVE_STORE.write(game.SAVE_PATH,saved) == OK,"write removed item fixture")
	game._load_game()
	check(game.life_state.data.quarantine.get("removed.food",0) == 4,"unknown item quarantined")
	game.player.position = Vector2(1250,1500)
	life.regions.travel("sile")
	game.villagers[0].data.money = 777
	game._save_game()
	game.player.position = Vector2(1250,1500)
	life.regions.travel("karakuyu")
	game._load_game()
	check(game.world.region_id == "sile" and game.villagers.size() == 6,"cross-region load")
	check(game.villagers[0].data.money == 777,"cross-region NPC persistence")
	check(game.villagers[0].data.uid == "sile:0","uid persisted")
	var corrupt: Dictionary = game.SAVE_STORE.read(game.SAVE_PATH)
	corrupt.coins = "not a number"
	check(game.SAVE_STORE.write(game.SAVE_PATH,corrupt) == OK,"corrupt semantic fixture")
	game.coins = 321
	game._load_game()
	check(game.coins == 321,"bad root fields must not mutate live game")
	var bad: Dictionary = game.life_state.snapshot()
	bad.needs.player.hunger = "invalid"
	check(not game.life_state.restore(bad).is_empty(),"invalid needs rejected")
	game.free()
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("LifeEdgesTest PASS")
	quit(0 if failures.is_empty() else 1)
