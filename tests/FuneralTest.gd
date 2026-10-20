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
	check(life.get("funerals")!=null,"physical funeral service")
	if life.get("funerals")!=null:
		var deceased: Dictionary = game.villagers[0].data
		var relative = game.villagers[1]
		relative.data.household_id = deceased.household_id
		relative.data.age = 26
		relative.data.life_hunger = 0
		deceased.dead = true
		life.burials.advance(life.state.now())
		var record: Dictionary = life.powers.data().deaths[deceased.uid]
		record.burial_at = int(life.state.now())+30
		life.funerals.tick()
		check(relative.move_mode=="life_funeral","relative walks to ceremony")
		game._update_routines()
		check(relative.move_mode=="life_funeral","routine preserves ceremony")
		check(not relative.route.is_empty(),"ceremony has a real walkable route")
		relative.simulation_paused = false
		for step in range(5000):
			relative._process(0.1)
			if relative.position.distance_to(relative.destination)<25: break
		check(relative.position.distance_to(relative.destination)<25,"relative physically reaches grave without teleport")
		life.funerals.tick()
		check(str(relative.data.uid) in record.get("funeral_attendees",[]),"arrival recorded")
		life.funerals.tick()
		check(record.funeral_attendees.size()==1,"arrival once")
		var validator = load("res://scripts/life/LifeState.gd").new()
		check(validator.restore(life.state.snapshot()).is_empty(),"funeral saves")
		record.burial_at = maxi(0,int(life.state.now())-90)
		life.funerals.tick()
		check(relative.move_mode!="life_funeral","ceremony releases routine")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("FuneralTest PASS")
	quit(0 if failures.is_empty() else 1)
