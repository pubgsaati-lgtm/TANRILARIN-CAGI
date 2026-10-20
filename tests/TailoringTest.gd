extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.cult_created = true
	game.coins = 100
	game._v07_install_home()
	game._v07_enter_home()
	game.life.community.install("workshop")
	game.omens.rules.set_amount("goods.cloth",4)
	game.omens.rules.set_amount("goods.dye",2)
	var success: bool = game.life.tailoring.produce(2).ok
	var due: float = game.life.community.data().production.due
	game.life.tailoring.advance(due-1)
	success = success and game.life.community.data().uniform_stock == 0
	game.life.tailoring.advance(due)
	game.life.tailoring.advance(due+1440)
	success = success and game.life.community.data().uniform_stock == 2
	game.villagers[1].data.follower = true
	game.villagers[1].data.loyalty = 10
	success = success and not game.life.tailoring.distribute(1).ok and game.life.community.data().uniform_stock == 2
	game.villagers[1].data.loyalty = 50
	success = success and game.life.tailoring.distribute(1).ok and game.villagers[1].data.uniform_mode == "meeting"
	game.free()
	if success: print("TailoringTest PASS")
	else: push_error("Tailoring costs or receipts failed")
	quit(0 if success else 1)
