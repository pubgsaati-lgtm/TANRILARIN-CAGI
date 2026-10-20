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
	check(life.get("tuning")!=null,"tuning loader exists")
	if life.get("tuning")!=null:
		var payload: Dictionary = life.tuning.config.duplicate(true)
		payload.burials.delay = 300
		payload.escort.loyalty = 90
		payload.ranks.student = 10
		check(life.tuning.apply(payload),"valid tuning accepted")
		var person: Dictionary = game.villagers[0].data
		person.dead = true
		life.burials.advance(life.state.now())
		check(life.powers.data().deaths[person.uid].burial_at==int(life.state.now())+300,"burial delay applied")
		var adult: Dictionary = game.villagers[1].data
		game.minute = 1080
		adult.follower = true
		adult.loyalty = 80
		adult.life_hunger = 0
		check(not life.escort.willing(adult),"escort uses edited loyalty")
		life.lessons.data().knowledge.faith = 5
		check(life.career.rank_name()=="Çırak","rank uses edited threshold")
		payload.escort.maximum = 11
		check(not life.tuning.apply(payload),"unsupported size rejected")
		check(life.tuning.config.escort.maximum==10,"invalid tuning atomic")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("LivingTuningTest PASS")
	quit(0 if failures.is_empty() else 1)
