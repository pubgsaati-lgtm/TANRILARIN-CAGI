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
	game.coins = 500
	game._v07_action("home_buy",{})
	game._v07_enter_home()
	life.worship.data().venues[life.state.data.region_id] = life.home_id
	check(not life.worship.take_position().ok,"visitor cannot bypass imam contract")
	check(life.get("personal_prayer")!=null,"personal prayer service exists")
	if life.get("personal_prayer")!=null:
		var prayer = life.personal_prayer
		check(prayer.has_method("request_npc"),"NPC personal visit service exists")
		game.v07_home.furniture.clear()
		game.v07_home.furniture.append({"type":7,"studio_id":"test_mat","asset":"res://assets/seccade.png","x":640.0,"y":450.0,"solid":false})
		game.v07_home.actor_position = Vector2(640,450)
		game.stamina = 50
		var witness = game.villagers[0]
		witness.data.age = 30
		witness.data.gender = "male"
		witness.data.believes_in_creator = true
		witness.data.trust = 40
		life.state.data.known_people[str(witness.data.uid)] = true
		game.v07_home.guest_frame = [{"id":int(witness.data.id),"x":700.0,"y":450.0}]
		game.v07_home.guest_positions[str(int(witness.data.id))] = Vector2(640,450)
		check(not prayer.start().ok,"occupied mat blocked")
		game.v07_home.guest_positions[str(int(witness.data.id))] = Vector2(700,450)
		check(prayer.start().ok,"visitor starts near mat")
		prayer.advance(life.state.now(),life.state.now()+59)
		check(game.stamina==50,"no early reward")
		prayer.cancel()
		check(game.stamina==50,"cancel does not reward")
		check(prayer.start().ok,"can restart")
		prayer.advance(life.state.now(),life.state.now()+60)
		check(game.stamina==55,"first completion restores five stamina")
		check(witness.data.trust==41,"nearby eligible known witness gains one trust")
		check(prayer.start().ok,"can pray twice")
		prayer.advance(life.state.now(),life.state.now()+60)
		check(game.stamina==55,"daily reward capped")
		check(witness.data.trust==41,"witness daily trust capped")
		var contract: Dictionary = {"region":life.state.data.region_id,"venue":"another_mosque","accepted":0}
		life.career.data().contract = contract
		check(not life.worship.take_position().ok,"other mosque contract rejected")
		contract.venue = life.home_id
		check(not life.worship.take_position().ok,"no active prayer meeting rejected")
		var meeting: Dictionary = {"region":life.state.data.region_id,"venue":life.home_id,"starts_at":life.state.now(),"duration":30,"status":"gathering","worship":"test"}
		life.state.data.meetings["prayer_test"] = meeting
		check(not life.worship.take_position().ok,"distant mihrab rejected without teleport")
		game.v07_home.actor_position = life.worship.leader_position(life.home_id,life.state.data.region_id)
		check(life.worship.take_position().ok,"matching contract at active mihrab accepted")
		life.state.data.meetings.erase("prayer_test")
		life.career.data().contract = {}
		game.v07_home.actor_position = Vector2(800,450)
		check(not prayer.start().ok,"remote start blocked")
		game.v07_home.actor_position = Vector2(640,450)
		check(prayer.start().ok,"start before departure")
		game.v07_home.actor_position = Vector2(800,450)
		prayer.tick()
		check(prayer.data().active.is_empty(),"departure cancels reservation")
		var errors: Array = life.state.restore(life.state.snapshot())
		check(errors.is_empty(),"prayer state saves and restores: "+str(errors)+" "+str(prayer.data()))
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("PersonalPrayerTest PASS")
	quit(0 if failures.is_empty() else 1)
