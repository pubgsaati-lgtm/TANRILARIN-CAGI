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
	game.player.set_physics_process(false)
	var life = game.life
	# This scenario exercises effects after their learning prerequisites.
	life.knowledge.data().learned.append_array(["spell.rain","spell.fire"])
	var owner = game.villagers[0]
	owner.data.trust = 90
	game.player.position = Vector2(owner.data.home_x,owner.data.home_y)
	life.state.data.known_people[str(owner.data.uid)] = true
	owner.position = game.player.position
	owner.visible = true
	owner.data.inside = false
	owner.move_mode = "routine"
	var offer: Dictionary = life.properties.offer_donation("karakuyu.home_0",0)
	check(offer.ok,"eligible donation offer")
	if offer.ok:
		check(life.properties.accept_donation("karakuyu.home_0",offer.offer_id).ok,"accept donation")
		check(not life.properties.accept_donation("karakuyu.home_0",offer.offer_id).ok,"no duplicate donation")
		check(life.state.data.properties["karakuyu.home_0"].residents == [0],"residents stay")
		check(life.enter("karakuyu.home_0").ok,"enter donated home")
		game._v07_home_action("exit",{})
	var plot: Dictionary = life.state.data.properties["karakuyu.plot"]
	game.player.position = Vector2(plot.x,plot.y)
	game.wood = 20
	game.stone = 10
	check(life.properties.build("karakuyu.plot").ok,"build starts")
	check(not life.properties.build("karakuyu.plot").ok and game.wood == 10,"no double build cost")
	life.properties.advance(float(plot.due)-1)
	check(not plot.built,"not finished early")
	life.properties.advance(float(plot.due))
	check(plot.built,"finished on time")
	owner.data.follower = true
	owner.data.dead = false
	owner.data.attack_target = -1
	game.coins = 10
	var starts: float = life.state.now()+180
	while not life.messages.availability("karakuyu",starts).ok: starts += 30
	var scheduled: Dictionary = life.messages.schedule("karakuyu",starts)
	check(life.messages.send(scheduled.id).ok,"courier sent")
	check(not life.messages.send(scheduled.id).ok and game.coins == 8,"single courier charge")
	life.messages.advance(life.state.now()+119)
	check(not life.state.data.messages[scheduled.id].delivered,"not delivered early")
	life.messages.advance(life.state.now()+120)
	check(life.state.data.meetings[scheduled.id].notified_ids.has(0),"delivery")
	life.messages.advance(starts)
	check(owner.move_mode == "life_meeting","meeting walks")
	owner.position = Vector2(1285,1075)
	life.messages.advance(starts+1)
	check(life.state.data.meetings[scheduled.id].attendee_ids.has(0),"arrived attendance")
	life.catalog.entries["spell.rain"].chance = 100
	game.omens.rules.set_amount("core.herb",10)
	game.mana = 100
	check(life.effects.cast("spell.rain",{},true).ok,"rain cast")
	game.climate.advance(120,game.day,game._season(),"Açık")
	check(game.climate.rain >= 0.7,"rain persists")
	var house: Dictionary = life.state.data.properties["karakuyu.home_1"]
	game.player.position = Vector2(house.x,house.y)
	var victim = game.villagers[1]
	victim.position = game.player.position
	victim.data.hp = 100
	life.catalog.entries["spell.fire"].chance = 100
	game.omens.rules.set_amount("core.wax",10)
	game.mana = 100
	check(life.effects.cast("spell.fire",{"property":"karakuyu.home_1"},true).ok,"fire cast")
	check(victim.move_mode == "life_escape","evacuation")
	var deadline: float = house.burn_until
	game._save_game()
	game._load_game()
	check(not life.state.data.properties.has("karakuyu.home_1.0"),"no float identity duplicate")
	check(victim.move_mode == "life_escape","restore evacuation")
	life.effects.advance(deadline)
	check(int(victim.data.hp) == 40,"trapped injury")
	life.effects.advance(deadline)
	check(int(victim.data.hp) == 40,"fire once")
	game.player.position = owner.position
	life.requests.add_status(owner.data,"illness",30,-1)
	owner.data.attack_target = -1
	owner.move_mode = "routine"
	owner.position += Vector2(180,0)
	life.calls.proclaim("Şifa isteyen gelsin",[0])
	life.calls.advance(life.state.now())
	check(owner.move_mode == "life_call" and owner.position.distance_to(owner.destination)>40,"call walks, no teleport")
	var original: Vector2 = owner.position
	owner.simulation_paused = false
	owner._process(0.25)
	check(owner.position != original,"walking animation advances")
	game.free()
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("WorldConsequencesTest PASS")
	quit(0 if failures.is_empty() else 1)
