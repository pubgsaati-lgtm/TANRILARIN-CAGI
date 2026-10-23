extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var life = game.life
	life.community.enable()
	life.supply.advance(life.state.now())
	var success: bool = life.supply.available("karakuyu","fish")==0 and life.supply.available("sile","fish")>0
	life.supply.take("sile","fish",3)
	var amount: int = life.supply.available("sile","fish")
	life.supply.advance(life.state.now())
	success = success and life.supply.available("sile","fish")==amount
	var buyer: Dictionary = game.villagers[0].data
	var seller: Dictionary = game.villagers[1].data
	buyer.money = 10
	seller.money = 20
	var shop := {"stock":{"food.bread":1}}
	life.supply.demand("test",{"owner":1,"region":"karakuyu","definition":{"goods":{"food.bread":{"buy":2}}}},shop,3)
	success = success and buyer.money==10 and seller.money==20 and shop.stock["food.bread"]==1
	game.minute = 600
	game.villagers[1].data.life_statuses.clear()
	game.villagers[1].data.inside = false
	game.villagers[1].move_mode = "work"
	life.catalog.entries["test"] = {"id":"test","kind":"shop","region":"karakuyu","x":500,"y":500,"goods":{"food.bread":{"buy":2,"sell":1,"stock":1}}}
	life.visits.register_door("test",{"kind":"shop","shop_id":"test","owner_id":1,"position":Vector2(500,500)})
	life.workplace_staff.register("test","karakuyu",1,"bakery")
	game.villagers[1].position = Vector2(500,500)
	life.supply.demand("test",{"owner":1,"region":"karakuyu","definition":{"goods":{"food.bread":{"buy":2}}}},shop,3)
	success = success and buyer.money==8 and seller.money==22 and shop.stock["food.bread"]==0
	var snapshot: Dictionary = life.state.snapshot()
	var validator = load("res://scripts/life/LifeState.gd").new()
	success = success and validator.restore(snapshot).is_empty()
	snapshot.resource_economy.karakuyu.stock.forest = -1
	success = success and not validator.restore(snapshot).is_empty()
	game.free()
	if success: print("SupplyEconomyTest PASS")
	else: push_error("Resource limits, transaction conservation or validation failed")
	quit(0 if success else 1)
