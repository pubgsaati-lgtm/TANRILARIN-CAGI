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
	var visits = game.life.get("visits")
	if visits==null:
		visits = load("res://scripts/life/VisitsAndShops.gd").new()
		visits.setup(game.life)
	visits.configure_region()
	var id := "karakuyu.butcher"
	var door: Dictionary = visits.doors[id]
	var owner = visits.resident(door)
	for person in game.villagers: person.set_process(false)
	game.minute = 600
	owner.data.dead = false
	owner.data.trust = 40
	owner.data.inside = false
	owner.visible = true
	owner.move_mode = "routine"
	owner.position = visits.door_point(door)
	game.player.position = owner.position
	check(visits.shop_access(id).ok,"present owner opens store")
	game.minute = 1260
	check(not visits.shop_access(id).ok,"closed hours refuse store")
	game.minute = 600
	owner.position += Vector2(500,0)
	check(not visits.shop_access(id).ok,"absent owner refuses store")
	owner.position = game.player.position
	owner.data.dead = true
	check(not visits.shop_access(id).ok,"dead owner refuses store")
	owner.data.dead = false
	owner.data.trust = 40
	check(visits.enter(id).ok,"store entry")
	check(not game.life.sleeping.hours(1).ok,"shop is not player bedroom")
	check(not game.life.storage.transfer(game.life.home_id,"wood",1,true).ok,"shop cannot access home storage")
	check(not game.life.storage.consume({"wood":1},game.life.home_id).ok,"shop cannot consume home supplies")
	check(not visits.trade_access(id),"trade requires approach to owner")
	visits.room.actor_position = Vector2(640,375)
	check(visits.trade_access(id),"near keeper trade")
	visits.close()
	check(not visits.trade_access(id),"leaving invalidates trade")
	var home_id := "test.home"
	owner.data.home_x = 600
	owner.data.home_y = 600
	owner.position = Vector2(600,600)
	owner.data.inside = true
	game.life.state.data.known_people[str(owner.data.uid)] = true
	owner.data.life_statuses.clear()
	owner.data.hostility = 0
	owner.data.anger = 0
	visits.register_door(home_id,{"kind":"home","position":Vector2(600,630),"resident_id":int(owner.data.id)})
	game.player.position = Vector2(600,630)
	check(not visits.enter(home_id).ok,"uninvited entry refused")
	check(visits.knock(home_id).ok,"knock starts wait")
	check(not visits.invitations.has(home_id),"knock is delayed")
	visits.tick(1.5)
	check(visits.invitations.has(home_id),"awake resident invites")
	check(visits.enter(home_id).ok,"invited home entry")
	check(owner.position==Vector2(600,600) and owner.data.inside,"resident remains actual home occupant")
	visits.close()
	visits.invitations.clear()
	game.minute = 1300
	visits.knock(home_id)
	visits.tick(1.5)
	check(not visits.invitations.has(home_id),"sleeping resident does not invite")
	var managed_owner = owner
	managed_owner.data.business_id = "karakuyu.business_test"
	managed_owner.data.work_x = 1777.0
	managed_owner.data.work_y = 888.0
	game.life.state.data.businesses["karakuyu.business_test"] = {"region":"karakuyu","owner":int(managed_owner.data.id),"status":"open","type":"smith","definition":{"id":"karakuyu.business_test","kind":"shop","region":"karakuyu","name":"Managed test","x":1777.0,"y":888.0,"goods":{"goods.tool":{"buy":8,"sell":3,"stock":6}}}}
	visits.configure_region()
	check(managed_owner.data.work_x==1777.0 and managed_owner.data.work_y==888.0,"managed business coordinates preserved")
	check(visits.owner_shop(managed_owner).get("shop_id")=="karakuyu.business_test","managed owner registered with actual business")
	var first_owner: int = int(visits.doors[id].owner_id)
	game.villagers.reverse()
	visits.configure_region()
	check(int(visits.doors[id].owner_id)==first_owner,"default owners stable across actor ordering")
	game.minute = 1080
	managed_owner.position = Vector2(1777,888)
	managed_owner.data.inside = false
	managed_owner.move_mode = "routine"
	check(visits.shop_access("karakuyu.business_test").ok,"vendor remains open during evening shopping")
	visits.audio.stop()
	await create_timer(0.15).timeout
	game.free()
	visits = null
	await process_frame
	for message in failures: push_error(message)
	if failures.is_empty(): print("VisitsAndShopsTest PASS")
	quit(0 if failures.is_empty() else 1)
