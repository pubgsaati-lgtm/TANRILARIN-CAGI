extends SceneTree

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(value: bool, message: String) -> void:
	if not value: failures.append(message)

func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var life = game.life
	check(life.get("burials") != null,"burial module")
	check(life.get("powers") != null,"power module")
	if life.get("burials") != null and life.get("powers") != null:
		var dead: Dictionary = game.villagers[0].data
		dead.dead = true
		dead.death_cause = "fire"
		var moved: Dictionary = game.villagers[1].data
		moved.dead = true
		moved.moved_to = "sile"
		life.burials.advance(life.state.now())
		var records: Dictionary = life.state.data.living.deaths
		check(records.has(str(dead.uid)),"death keyed by stable uid")
		check(not records.has(str(moved.uid)),"migration is not death")
		check(records[str(dead.uid)].cause == "fire","cause retained")
		life.burials.advance(life.state.now())
		check(records.size()==1,"death not duplicated")
		life.burials.advance(life.state.now()+180)
		# Burial is now a staged ceremony; the substitute completes it after the invitation window.
		life.funerals.advance(float(records[str(dead.uid)].invite_until)+1000)
		check(records[str(dead.uid)].buried,"burial advances")
		var at: Vector2 = life.burials.position_for(records[str(dead.uid)])
		check(not game.world.find_route(Vector2(1250,780),at+Vector2(0,24)).is_empty(),"cemetery reachable from square")
		game.player.position = at
		check(life.burials.pray(str(dead.uid)).ok,"grave prayer")
		var power: int = life.powers.value("ilahi")
		check(power>0,"grave prayer grants divine power")
		check(not life.burials.pray(str(dead.uid)).ok,"grave reward cannot farm")
		check(life.powers.value("ilahi")==power,"duplicate prayer no reward")
		check(life.powers.reward("fire","target.house"),"dark action reward")
		check(life.powers.value("cinni")>0,"dark power changes")
		check(not life.powers.reward("fire","target.house"),"same target cooldown")
		var validator = load("res://scripts/life/LifeState.gd").new()
		var saved: Dictionary = life.state.snapshot()
		check(validator.restore(saved).is_empty(),"living state validates")
		saved.living.powers.ilahi = 999
		check(not validator.restore(saved).is_empty(),"invalid power rejected")
		saved = life.state.snapshot()
		saved.erase("living")
		check(validator.restore(saved).is_empty(),"legacy missing module migrates")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("LivingLedgerTest PASS")
	quit(0 if failures.is_empty() else 1)
