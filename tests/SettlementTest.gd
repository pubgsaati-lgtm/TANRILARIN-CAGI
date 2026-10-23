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
	check(life.community.enable().ok,"enable settlement")
	var owner = game.villagers[0]
	owner.data.money = 100
	check(not life.settlement.propose("karakuyu",0,"fisher").ok,"fishing requires flagged water")
	check(life.settlement.propose("karakuyu",0,"bakery").ok,"bakery starts")
	game.villagers[1].data.money = 100
	check(not life.settlement.propose("karakuyu",1,"bakery").ok,"same shop cap")
	var job: Dictionary = life.state.data.businesses["karakuyu.business_0"]
	life.settlement.advance(float(job.due)-1)
	check(job.status == "construction","not instant opening")
	life.settlement.advance(float(job.due)+2880)
	check(job.status == "open","shop opens across time jump")
	var money: int = owner.data.money
	var stock: Dictionary = life.state.data.shops["karakuyu.business_0"].duplicate(true)
	life.settlement.advance(float(job.due)+2880)
	life.economy.restock(game.day+20)
	check(owner.data.money == money and life.state.data.shops["karakuyu.business_0"] == stock,"no duplicate production or free restock")
	game.minute = 600
	owner.data.inside = false
	owner.data.life_statuses.clear()
	owner.visible = true
	owner.move_mode = "work"
	owner.position = Vector2(job.definition.x,job.definition.y)
	game.life.visits.register_managed_shops()
	game.player.position = owner.position
	check(game.life.visits.enter("karakuyu.business_0").ok,"enter actual bakery")
	game.life.visits.room.actor_position = Vector2(640,445)
	game.coins = 20
	check(life.economy.buy("karakuyu.business_0","food.bread",1).ok,"real bakery purchase")
	check(owner.data.money == money+2,"revenue credited to owner")
	check(not life.economy.buy("karakuyu.business_0","food.raw_meat",1).ok,"bakery cannot sell meat")
	game.life.visits.close()
	game._save_game()
	game._load_game()
	check(life.catalog.entries.has("karakuyu.business_0"),"shop restored from save")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("SettlementTest PASS")
	quit(0 if failures.is_empty() else 1)
