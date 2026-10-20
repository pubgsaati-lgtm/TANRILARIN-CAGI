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
	check(life.storage.has_method("recover"),"ruin recovery")
	if life.storage.has_method("recover"):
		var identifier := "karakuyu.founder_home"
		var home: Dictionary = life.state.data.properties[identifier]
		home.owners = [-1]
		home.damage = 100
		game.player.position = Vector2(home.x,home.y)
		life.state.data.depots[identifier] = {"wood":30}
		var before: int = game.wood
		check(life.storage.recover(identifier,"wood",10).ok,"owner salvages stored resources")
		check(game.wood==before+10 and life.state.data.depots[identifier].wood==20,"exact conservation")
		home.burn_until = life.state.now()+60
		check(not life.storage.recover(identifier,"wood",1).ok,"active fire prevents salvage")
		home.erase("burn_until")
		home.owners = [0]
		check(not life.storage.recover(identifier,"wood",1).ok,"other owners protected")
		check(not life.storage.recover(identifier,"wood",-1).ok,"negative rejected")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("StorageRecoveryTest PASS")
	quit(0 if failures.is_empty() else 1)
