extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(value: bool, message: String) -> void:
	if not value: failures.append(message)
func simulate(chunk: int) -> Dictionary:
	seed(412)
	var game = load("res://scripts/Game.gd").new()
	# Manual-clock fixture: no first-frame NPC activity before the initial snapshot.
	game.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.life.set_process(false)
	game.player_hp = 100000
	# Both paths use the same offscreen night placement; ordinary walking is not batch-invariant.
	game.speed_multiplier = 8.0
	game.life.community.enable()
	# Keep employment/population fixed; migrant physical arrival and wages have separate tests.
	game.life.population.data().migration_trial_started = true
	game.life.population.data().last_day = game.day+40
	game.villagers[0].data.money = 100
	game.life.settlement.propose("karakuyu",0,"bakery")
	var started := Time.get_ticks_msec()
	var end: float = game._absolute_minutes()+43200
	while game._absolute_minutes()<end and not game.game_over:
		var before: float = game._absolute_minutes()
		game._advance_time(minf(chunk,end-before))
		if game._absolute_minutes()<=before: break
	check(is_equal_approx(game._absolute_minutes(),end),"full thirty days simulated after acknowledging warning interruptions")
	var wallets: Array = []
	for person in game.villagers:
		check(int(person.data.money)>=0,"nonnegative wallet after thirty days")
		for amount in person.data.get("personal_stock",{}).values(): check(int(amount)>=0,"nonnegative personal inventory")
		wallets.append({"money":int(person.data.money),"stock":person.data.get("personal_stock",{}).duplicate(),"meal":person.data.get("daily_meal",-1)})
	for shop in game.life.state.data.shops.values():
		for amount in shop.stock.values(): check(int(amount)>=0,"nonnegative shop stock")
	var snapshot: Dictionary = game.life.state.snapshot()
	check(game.life.state.restore(snapshot).is_empty(),"long simulation save validates")
	var output := {"wallets":wallets,"shops":snapshot.shops,"supply":snapshot.resource_economy}
	print("Thirty-day simulation milliseconds: ",Time.get_ticks_msec()-started)
	game.free()
	return output
func run() -> void:
	var bulk: Dictionary = await simulate(43200)
	var small: Dictionary = await simulate(60)
	check(bulk==small,"bulk and hourly simulation agree")
	var game = load("res://scripts/Game.gd").new()
	# Manual-clock fixture: no first-frame NPC activity before the initial snapshot.
	game.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var target = game.villagers[0]
	var witness = game.villagers[1]
	var distant = game.villagers[2]
	target.position = Vector2(1200,900)
	witness.position = Vector2(1230,900)
	distant.position = Vector2(100,100)
	witness.visible = true
	witness.data.inside = false
	distant.visible = true
	distant.data.inside = false
	var trust: int = witness.data.trust
	var distant_trust: int = distant.data.trust
	game.life.social_life.witness_healing(target)
	check(witness.data.trust==trust+2 and distant.data.trust==distant_trust,"only actual nearby witness changes trust")
	game.life.social_life.witness_healing(target)
	check(witness.data.trust==trust+2,"witness reward deduplicated")
	var malformed: Dictionary = game.life.state.snapshot()
	malformed.living.stories = {"bad":{"due":"broken"}}
	check(not game.life.state.restore(malformed).is_empty(),"malformed story save rejected")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("LivingWorld2Test PASS")
	quit(0 if failures.is_empty() else 1)
