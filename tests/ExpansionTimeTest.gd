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
	game.villagers[0].data.money = 100
	game.life.settlement.propose("karakuyu",0,"bakery")
	for iteration in range(4320/chunk): game._advance_time(chunk)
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
