extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(value: bool, message: String) -> void:
	if not value: failures.append(message)
func walk(person, life) -> void:
	person.simulation_paused = false
	for step in range(7000):
		person._process(0.1)
		life.property_links.tick()
		if not life.property_links.reserved(person.data): break
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var life = game.life
	var actor = game.villagers[2]
	actor.data.follower = true
	actor.data.age = 26
	actor.data.dead = false
	game.player.position = actor.position
	var source := "karakuyu.home_4"
	var destination := "karakuyu.spare"
	for identifier in [source,destination]:
		life.state.data.properties[identifier].owners = [-1]
		check(life.storage.authorize(identifier,2,true).ok,"grant warehouse access")
	life.storage.initialize()
	life.state.data.depots[source].wood = 7
	life.state.data.depots[destination].wood = 0
	check(life.property_links.order(2,source,destination,"wood",3).ok,"hauling order")
	check(life.state.data.depots[source].wood==7,"order does not teleport inventory")
	life.property_links.tick()
	game._update_routines()
	check(actor.move_mode=="life_hauling","routine preserves hauling")
	walk(actor,life)
	check(life.state.data.depots[source].wood==4,"source debited once")
	check(life.state.data.depots[destination].wood==3,"physical arrival delivers")
	life.property_links.tick()
	check(life.state.data.depots[destination].wood==3,"delivery cannot replay")
	var validator = load("res://scripts/life/LifeState.gd").new()
	check(validator.restore(life.state.snapshot()).is_empty(),"hauling save valid")
	game.player.position = actor.position
	check(life.property_links.order(2,source,destination,"wood",2).ok,"second carrying job")
	for step in range(7000):
		actor._process(0.1)
		life.property_links.tick()
		if life.property_links.jobs().get(str(actor.data.uid),{}).get("stage","")=="deliver": break
	check(life.property_links.jobs().get(str(actor.data.uid),{}).get("cargo",0)==2,"cargo physically picked up")
	check(validator.restore(life.state.snapshot()).is_empty(),"in-flight cargo save valid")
	life.state.data = validator.snapshot()
	life.storage.authorize(destination,2,false)
	life.property_links.tick()
	check(not life.property_links.reserved(actor.data),"revoked permission cancels delivery")
	check(int(actor.data.get("personal_stock",{}).get("wood",0))==2,"cancelled cargo preserved on NPC")
	check(life.state.data.depots[source].wood==2 and life.state.data.depots[destination].wood==3,"no stock duplication after restore")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("HaulingTest PASS")
	quit(0 if failures.is_empty() else 1)
