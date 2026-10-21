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
	life.knowledge.data().learned.append_array(["spell.fire","spell.nightmare"])
	game.cult_created = true
	life.lessons.data().knowledge.faith = 15
	for uid in ["karakuyu:3","sile:2"]: life.state.data.known_people[uid] = true
	var ops = life.operations
	ops.ensure_world()
	var actor = game.villagers[0]
	var victim = game.villagers[3]
	actor.data.follower = true
	actor.data.loyalty = 100
	actor.data.fear = 100
	actor.move_mode = "routine"
	actor.position = Vector2(1200,1000)
	victim.position = Vector2(1400,1000)
	victim.data.hp = 100
	life.catalog.entries["order.assault"].chance = 100
	var started: Dictionary = ops.start("order.assault",{"region":"karakuyu","npc":3},"follower",true,"karakuyu:0")
	check(started.ok,"assault accepted for scheduling")
	var job: Dictionary = life.state.data.operations[started.id]
	job.accept_roll = 1
	ops.advance(float(job.created)+500)
	check(job.stage == "travel" and actor.move_mode == "life_operation","active actor walks before effect")
	check(victim.data.hp == 100,"no remote hit before arrival")
	check(not game.omens.eligible(actor),"operation actor unavailable for ritual")
	actor.simulation_paused = false
	var previous: Vector2 = actor.position
	actor._process(0.2)
	check(actor.position != previous,"real animation movement")
	actor.position = victim.position+Vector2(20,0)
	ops.advance(float(job.created)+501)
	check(victim.data.hp == 70 and job.applied,"arrived assault applies")
	check(game.suspicion == 0,"follower seen does not automatically reveal player")
	var evidence: Dictionary = life.state.data.evidence.values().back()
	check(evidence.actor == "karakuyu:0" and evidence.issuer == "","witness identifies actor only")
	ops.advance(float(job.created)+700)
	check(job.stage == "return" and actor.move_mode == "life_operation","return walks")
	actor.position = Vector2(actor.data.home_x,actor.data.home_y)
	ops.advance(float(job.created)+701)
	check(job.stage == "finished" and not ops.reserved("karakuyu:0"),"return releases actor")
	ops.advance(float(job.created)+800)
	check(victim.data.hp == 70,"assault no repeat")
	var refused: Dictionary = ops.start("order.assault",{"region":"karakuyu","npc":3},"follower",true,"karakuyu:0")
	var refusal: Dictionary = life.state.data.operations[refused.id]
	actor.data.loyalty = 0
	actor.data.fear = 0
	refusal.accept_roll = 100
	refusal.report_roll = 1
	ops.advance(float(refusal.due))
	check(refusal.stage == "cancelled" and game.suspicion == 10,"refusal and report persisted")
	var suspicion: int = game.suspicion
	ops.advance(float(refusal.due)+100)
	check(game.suspicion == suspicion,"report only once")
	life.state.data.known_people["karakuyu:3"] = true
	victim.data.trust = 90
	check(ops.directory(victim.data.name,"friendly").size() == 1,"known relationship filter")
	check(not ops.start("spell.fire",{"region":"sile","property":"karakuyu.home_0"},"ritual",true).ok,"cross-region property mismatch rejected")
	check(not life.effects.cast("order.assault",{"npc":3},true).ok,"cannot bypass follower method")
	game.mana = 100
	game.omens.rules.set_amount("core.wax",10)
	var delayed: Dictionary = ops.start("spell.nightmare",{"region":"sile","npc":2},"delayed",true)
	check(delayed.ok,"delayed method available")
	var delayed_job: Dictionary = life.state.data.operations[delayed.id]
	delayed_job.roll = 1
	game.inside_home = true
	var minute: float = game.minute
	game._process(0.25)
	check(game.minute > minute,"world clock advances indoors with pending operation")
	game.inside_home = false
	game._save_game()
	game._load_game()
	check(life.state.data.operations.has(delayed.id),"actual disk save keeps operations")
	ops.advance(float(delayed_job.created)+1000)
	check(life.regions.profile("sile",2).life_statuses.has("nightmare"),"delayed effect uses correct village")
	var remote_name: String = life.regions.profile("sile",2).name
	life.regions.capture_current()
	life.regions.load_region("sile")
	check(game.villagers[2].data.name == remote_name and game.villagers[2].data.life_statuses.has("nightmare"),"first visit retains remote state")
	var definitions: Array = []
	for index in range(1000):
		var entry: Dictionary = life.catalog.entries["spell.nightmare"].duplicate(true)
		entry.id = "test.remote_"+str(index)
		definitions.append(entry)
	check(life.catalog.validate(definitions).is_empty(),"1000 remote definitions validate")
	for entry in definitions: life.catalog.entries[entry.id] = entry
	check(life.catalog.query("effect","",990,25).size() == 16,"large catalog paginates")
	game.free()
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("RemoteEdgesTest PASS")
	quit(0 if failures.is_empty() else 1)
