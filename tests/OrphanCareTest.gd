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
	var child: Dictionary = game.villagers[0].data
	var adult: Dictionary = game.villagers[1].data
	child.age = 10
	adult.age = 30
	var source: String = life.households.home_of("karakuyu",0)
	var target: String = life.households.home_of("karakuyu",1)
	life.state.data.properties[source].damage = 100
	life.demography.guardian(child,"karakuyu")
	check(child.guardian_uid==adult.uid,"family guardian chosen")
	check(life.households.home_of("karakuyu",0)==target,"child rehoused with guardian")
	check(0 in life.state.data.properties[source].owners,"inherited title retained")
	check(0 not in life.state.data.properties[source].residents,"old residence released")
	life.demography.guardian(child,"karakuyu")
	check(life.state.data.properties[target].residents.count(0)==1,"rehousing idempotent")
	var validator = load("res://scripts/life/LifeState.gd").new()
	check(validator.restore(life.state.snapshot()).is_empty(),"care saves")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("OrphanCareTest PASS")
	quit(0 if failures.is_empty() else 1)
