extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(value: bool, text: String) -> void:
	if not value: failures.append(text)
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var life = game.life
	life.community.enable()
	game.villagers[0].data.money = 50
	var uid: String = game.villagers[0].data.uid
	var destination: Dictionary = life.state.data.properties["sile.home_5"]
	destination.residents.clear()
	var moved: Dictionary = life.households.migrate(game.villagers[0].data.household_id,"karakuyu","sile")
	check(moved.ok,"whole family moves: "+moved.reason)
	check(life.regions.people("sile").size()==8,"two family members arrive")
	check(life.operations.profile(uid).get("uid","")==uid and not life.operations.profile(uid).get("dead",true),"stable uid resolves living migrant")
	check(game.villagers[0].data.has("moved_to"),"old local slot preserved")
	var snapshot: Dictionary = life.state.snapshot()
	var validator = load("res://scripts/life/LifeState.gd").new()
	check(validator.restore(snapshot).is_empty(),"migration save validates")
	var before: int = int(life.operations.profile(uid).money)
	life.households.advance(life.state.now()+43200)
	var after: int = int(life.operations.profile(uid).money)
	life.households.advance(life.state.now()+43200)
	check(int(life.operations.profile(uid).money)==after and after<=before-5,"rent once per due month")
	var broken: Dictionary = life.state.snapshot()
	broken.properties["sile.home_5"].lease.next = "invalid"
	var intact: Dictionary = validator.snapshot()
	check(not validator.restore(broken).is_empty() and validator.snapshot()==intact,"invalid lease rejected atomically")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("HouseholdMigrationTest PASS")
	quit(0 if failures.is_empty() else 1)
