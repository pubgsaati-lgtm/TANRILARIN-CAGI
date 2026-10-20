extends SceneTree
func _initialize() -> void: call_deferred("run")
func simulate(split: bool) -> Dictionary:
	seed(513)
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	game.set_process(false)
	await process_frame
	game.player_hp = 10000
	game.day = 12
	game.minute = 480
	game.life.community.enable()
	game.villagers[0].data.money = 100
	game.life.settlement.propose("karakuyu",0,"bakery")
	if split:
		for step in range(12): game._advance_time(360)
	else: game._advance_time(4320)
	var result := {"money":game.villagers[0].data.money,"stock":game.life.state.data.shops["karakuyu.business_0"].stock.duplicate(true),"business":game.life.state.data.businesses["karakuyu.business_0"].duplicate(true)}
	game.free()
	return result
func run() -> void:
	var one: Dictionary = await simulate(false)
	var split: Dictionary = await simulate(true)
	var success: bool = one == split
	if success: print("SettlementTimeTest PASS")
	else:
		push_error("Split and bulk time diverged: "+str(one)+" / "+str(split))
	quit(0 if success else 1)
