extends SceneTree
func _initialize() -> void: call_deferred("run")
func simulate(chunk: int) -> Dictionary:
	seed(501)
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	game.set_process(false)
	await process_frame
	game.day = 12
	game.minute = 480
	game.player_hp = 10000
	game.life.community.enable()
	# Keep this economic calendar fixture fixed: migrant walking/payroll has its own tests.
	game.life.population.data().migration_trial_started = true
	game.life.population.data().last_day = game.day+10
	game.villagers[0].data.money = 100
	game.life.settlement.propose("karakuyu",0,"bakery")
	# A warning interrupts a skip; explicitly continue to the same requested clock target.
	var end: float = game._absolute_minutes()+4320
	while game._absolute_minutes()<end and not game.game_over:
		var before: float = game._absolute_minutes()
		game._advance_time(minf(chunk,end-before))
		if game._absolute_minutes()<=before: break
	assert(is_equal_approx(game._absolute_minutes(),end),"Full three-day interval must be simulated")
	var wallets: Array = []
	for person in game.villagers: wallets.append(int(person.data.money))
	var value := {"wallets":wallets,"supply":game.life.state.data.resource_economy.duplicate(true),"shops":game.life.state.data.shops.duplicate(true)}
	game.free()
	return value
func run() -> void:
	var bulk: Dictionary = await simulate(4320)
	var incremental: Dictionary = await simulate(5)
	var success := bulk == incremental
	if success: print("ExpansionTimeTest PASS")
	else: push_error("Five-minute simulation and bulk skip differ: "+str(bulk)+" / "+str(incremental))
	quit(0 if success else 1)
