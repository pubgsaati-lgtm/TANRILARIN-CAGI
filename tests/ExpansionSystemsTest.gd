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
	life.community.enable()
	for module in ["districts","construction","households","social_groups","supply","broadcast_network"]:
		check(life.get(module) != null,module+" module exists")
	if life.get("districts") != null:
		game.coins = 500
		check(life.housing.expand().ok,"unlock actual district")
		check(game.world.nav_grid.region.size.x > 78,"navigation expands")
		check(game.player.world_size.x > 2496,"player and camera bounds expand")
		check(not game.world.find_route(Vector2(2400,1000),Vector2(2800,1000)).is_empty(),"district reachable")
		var plot := "karakuyu.district_0"
		check(float(life.state.data.properties[plot].x)>2496,"new plot outside old map")
		check(life.construction.start(plot,-1).ok,"staged construction starts")
		life.construction.advance(life.state.now()+1440)
		check(not life.state.data.properties[plot].built,"missing supplies pauses construction")
		game.wood = 100
		game.stone = 100
		check(life.construction.deliver(plot).ok,"deliver resources")
		for step in range(1,6): life.construction.advance(life.state.now()+step*360)
		check(life.state.data.properties[plot].built,"funded staged building completes")
		check(life.households.buy("karakuyu.spare","karakuyu",1).ok == false,"unlisted house not sold")
		var owner = game.villagers[1].data
		owner.money = 200
		var property: Dictionary = life.state.data.properties["karakuyu.spare"]
		property.price = 30
		check(life.households.buy("karakuyu.spare","karakuyu",1).ok,"NPC buys listed home")
		check(property.owners == [1],"NPC title transfer")
		life.social_groups.initialize()
		for index in [2,3]:
			game.villagers[index].data.follower = true
			game.villagers[index].data.loyalty = 5
			game.villagers[index].data.trust = 5
			game.villagers[index].data.doubt = 95
		life.social_groups.advance(life.state.now()+1440)
		check(not life.state.data.community.get("groups",{}).is_empty(),"dissent creates independent group")
		var groups: int = life.state.data.community.groups.size()
		life.social_groups.advance(life.state.now()+1440)
		check(life.state.data.community.groups.size() == groups,"same day cannot split twice")
		life.supply.advance(life.state.now()+1440)
		check(not life.state.data.resource_economy.is_empty(),"resource production persists")
		var before: Dictionary = life.state.data.resource_economy.duplicate(true)
		life.supply.advance(life.state.now()+1440)
		check(before == life.state.data.resource_economy,"resource day idempotent")
		var validator = load("res://scripts/life/LifeState.gd").new()
		check(validator.restore(life.state.snapshot()).is_empty(),"new state validates before saving")
		game._save_game()
		life.state.data.properties[plot].built = false
		game._load_game()
		check(game.world.nav_grid.region.size.x > 78,"district restored")
		check(life.state.data.properties[plot].built,"construction preserved")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("ExpansionSystemsTest PASS")
	quit(0 if failures.is_empty() else 1)
