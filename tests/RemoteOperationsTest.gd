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
	check(game.life.get("operations") != null,"persistent remote operations service exists")
	if game.life.get("operations") != null:
		var life = game.life
		life.knowledge.data().learned.append("spell.fire")
		game.cult_created = true
		life.lessons.data().knowledge.faith = 15
		var service = life.operations
		service.ensure_world()
		check(life.regions.people("sile").size() == 6,"unvisited population exists")
		var remote: Dictionary = life.regions.profile("sile",0)
		check(remote.uid == "sile:0","region qualified identity")
		check(service.directory("","friendly").is_empty(),"unknown relationship is hidden")
		for uid in ["karakuyu:1","karakuyu:2"]: life.state.data.known_people[uid] = true
		game.inside_home = true
		game.mana = 100
		game.omens.rules.set_amount("core.wax",20)
		life.catalog.entries["spell.fire"].chance = 100
		var started: Dictionary = service.start("spell.fire",{"region":"sile","property":"sile.home_0"},"ritual",true)
		check(started.ok,"remote fire starts indoors")
		if started.ok:
			var mana: int = game.mana
			var saved: Dictionary = life.state.snapshot()
			check(life.state.restore(saved).is_empty(),"operation roundtrip")
			var suspicion: int = game.suspicion
			service.advance(life.state.now()+500)
			check(life.state.data.properties["sile.home_0"].damage == 100,"remote property burns")
			check(game.suspicion == suspicion,"remote event does not reveal issuer")
			check(game.mana == mana,"no duplicate cost on resume")
			var operation: Dictionary = life.state.data.operations[started.id]
			check(operation.applied,"effect receipt")
			var burned_until: float = life.state.data.properties["sile.home_0"].burn_until
			service.advance(life.state.now()+600)
			check(life.state.data.properties["sile.home_0"].burn_until == burned_until,"effect applied once")
		game.inside_home = false
		var actor = game.villagers[0]
		actor.data.follower = true
		actor.data.loyalty = 100
		actor.data.fear = 100
		actor.move_mode = "routine"
		var delegated: Dictionary = service.start("order.assault",{"region":"karakuyu","npc":1},"follower",true,"karakuyu:0")
		check(delegated.ok,"follower order starts")
		check(not service.start("order.assault",{"region":"karakuyu","npc":2},"follower",true,"karakuyu:0").ok,"no double assignment")
		if delegated.ok:
			actor.data.follower = false
			service.advance(life.state.now()+1000)
			check(life.state.data.operations[delegated.id].stage == "cancelled","defection cancels order")
		var broken: Dictionary = life.state.snapshot()
		broken.operations["invalid"] = {"due":"bad"}
		check(not life.state.restore(broken).is_empty(),"malformed operation rejected")
	game.free()
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("RemoteOperationsTest PASS")
	quit(0 if failures.is_empty() else 1)
