extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var life = game.life
	life.community.enable()
	life.state.data.properties["karakuyu.spare"].for_rent = true
	var identifier: String = life.population.invite("Marangoz",2).id
	var before: int = game.villagers.size()
	life.population.advance(life.state.now()+1440)
	var success: bool = game.villagers.size()==before+2
	success = success and game.villagers[before].data.household_id == game.villagers[before+1].data.household_id
	success = success and life.population.data().visitors[identifier].status=="settled"
	life.population.advance(life.state.now()+1440)
	success = success and game.villagers.size()==before+2
	var validator = load("res://scripts/life/LifeState.gd").new()
	success = success and validator.restore(life.state.snapshot()).is_empty()
	game.free()
	if success: print("PopulationAutonomyTest PASS")
	else: push_error("Family admission/autonomy/save failed")
	quit(0 if success else 1)
