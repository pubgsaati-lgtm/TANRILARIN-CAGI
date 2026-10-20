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
	check(life.demography.has_method("deliver"),"birth module")
	if life.demography.has_method("deliver"):
		var parent: Dictionary = game.villagers[0].data
		var partner: Dictionary = game.villagers[1].data
		life.operations.ensure_world()
		var remote: Dictionary = life.regions.profile("sile",1)
		parent.partner_uid = remote.uid
		remote.partner_uid = parent.uid
		parent.birth_due = life.state.now()
		life.households.move_residence(partner,"karakuyu","karakuyu.home_0")
		check(not life.demography.deliver(parent,"karakuyu",life.state.now()).ok,"remote parent is not local resident with same numeric id")
		parent.partner_uid = partner.uid
		partner.partner_uid = parent.uid
		parent.birth_due = life.state.now()
		life.households.move_residence(partner,"karakuyu","karakuyu.home_0")
		var count: int = game.villagers.size()
		check(life.demography.deliver(parent,"karakuyu",life.state.now()).ok,"eligible household birth")
		check(game.villagers.size()==count+1,"child is actual NPC")
		var child = game.villagers[-1]
		check(child.data.age==0 and not child.data.follower and child.data.employment=="child","newborn state")
		check(not life.demography.deliver(parent,"karakuyu",life.state.now()).ok,"birth not duplicated")
		var uid: String = child.data.uid
		game._save_game()
		game._load_game()
		check(game.villagers.size()==count+1 and game.villagers[-1].data.uid==uid,"child persists")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("BirthTest PASS")
	quit(0 if failures.is_empty() else 1)
