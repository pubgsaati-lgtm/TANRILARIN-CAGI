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
	check(game.life.get("daily")!=null,"daily life service exists")
	if game.life.get("daily")!=null:
		var person = game.villagers[0]
		person.data.personal_stock = {"food.bread":2}
		person.data.life_hunger = 50
		game.life.daily.consume_meal(person.data,1)
		check(person.data.personal_stock["food.bread"]==1 and person.data.life_hunger==35,"meal consumes real inventory")
		game.life.daily.consume_meal(person.data,1)
		check(person.data.personal_stock["food.bread"]==1,"same meal cannot run twice")
		person.data.money = 20
		var visits = game.life.visits
		var door: Dictionary = visits.shop_door("karakuyu.market")
		var owner = visits.resident(door)
		game.minute = 18*60
		owner.data.inside = false
		owner.visible = true
		owner.position = visits.door_point(door)
		owner.move_mode = "work"
		person.position = visits.door_point(door)
		person.visible = true
		person.data.inside = false
		person.data.personal_stock.clear()
		var shop: Dictionary = game.life.state.data.shops["karakuyu.market"]
		var stock: int = shop.stock["food.bread"]
		game.life.conversation_care.outcomes().fund(person.data,3)
		check(game.life.conversation_care.outcomes().recall(person.data).is_empty(),"donation does not invent a purchase")
		person.position=game.life.shop_customers.entrance(game.life.visits.shop_door("karakuyu.market"))
		check(game.life.shop_customers.begin(person,"karakuyu.market"),"enter actual shop")
		game.life.shop_customers.tick(7)
		check(person.data.money==18 and shop.stock["food.bread"]==stock-1,"purchase transfers price and stock")
		check(not game.life.conversation_care.outcomes().recall(person.data).is_empty(),"actual purchase creates aid outcome")
		check(game.life.conversation_care.outcomes().record_for(person.data).funds==1,"only spent support consumed")
		check(game.life.state.restore(game.life.state.snapshot()).is_empty(),"aid outcome saves")
		person.position = Vector2.ZERO
		check(not game.life.daily.purchase(person,"karakuyu.market"),"no remote shopping")
		check(game.life.daily.phase(person.data,23*60)=="sleep","night sleep")
		check(game.life.daily.phase(person.data,7*60)=="breakfast","morning meal")
		person.data.employment = "unemployed"
		check(game.life.daily.phase(person.data,12*60)=="seek_work","unemployed not fake working")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("DailyLifeTest PASS")
	quit(0 if failures.is_empty() else 1)
