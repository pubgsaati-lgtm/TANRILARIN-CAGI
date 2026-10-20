extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(value: bool, message: String) -> void:
	if not value: failures.append(message)
func go(life, site: String) -> void:
	life.journey.data().x = life.exploration.SITES[site].x
	life.journey.data().y = life.exploration.SITES[site].y
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var life = game.life
	game.player.position = Vector2(1250,1500)
	check(life.journey.begin().ok,"journey begins at physical gate")
	check(not life.exploration.choose("cave",4).ok,"remote encounter rejected")
	go(life,"cave")
	check(not life.exploration.inspect("cave").ok,"cave requires clue")
	life.journey.data().x = 1100.0
	life.journey.data().y = 650.0
	life.exploration.discover("forest")
	go(life,"cave")
	check(life.exploration.enter_cave().ok,"physical cave entry")
	life.exploration.cave().x = life.exploration.ROOM.SEAL.x
	life.exploration.cave().y = life.exploration.ROOM.SEAL.y
	check(life.exploration.choose("cave",4).ok,"force cave creates consequence and map")
	check("treasure_map" in life.exploration.data().clues,"cave unlocks treasure map")
	check(life.requests.movement_multiplier(life.exploration.data().player)<1.0,"struck slows actual journey")
	check(not life.exploration.choose("cave",4).ok,"cave cannot repeat")
	life.exploration.cave().x = life.exploration.ROOM.ENTRY.x
	life.exploration.cave().y = life.exploration.ROOM.ENTRY.y
	check(life.exploration.exit_cave().ok,"physical cave exit")
	go(life,"dig")
	game.mana = 100
	var coins: int = game.coins
	check(life.exploration.choose("dig",2).ok and game.coins==coins,"first excavation only progresses")
	game._save_game()
	life.exploration.data().stages.dig = 0
	game._load_game()
	check(int(life.exploration.data().stages.dig)==1,"excavation progress survives disk save")
	check(life.exploration.choose("dig",2).ok and game.coins==coins+45,"second excavation pays once")
	check(not life.exploration.choose("dig",2).ok and game.coins==coins+45,"repeat treasure reward blocked")
	go(life,"fairy")
	check(life.exploration.choose("fairy",4).ok and "fairy" not in life.exploration.data().resolved,"leaving encounter preserves opportunity")
	game.omens.rules.set_amount("food.bread",0)
	check(not life.exploration.choose("fairy",2).ok and "fairy" not in life.exploration.data().resolved,"unaffordable choice has no reward receipt")
	check(life.exploration.choose("fairy",3).ok,"taking fairy water produces consequence")
	check(life.requests.learning_multiplier(life.exploration.data().player)<1,"nightmare reduces learning")
	check(not life.exploration.ask_clue(0).ok,"NPC clue cannot be collected remotely")
	var profile := {"life_statuses":{}}
	life.requests.add_status(profile,"grief",100,60)
	check(life.requests.social_modifier(profile)<0 and life.requests.movement_multiplier(profile)==1.0,"grief has distinct social consequence")
	life.requests.add_status(profile,"disability",100,-1)
	check(life.requests.movement_multiplier(profile)<1.0,"disability slows movement")
	life.requests.expire(profile,life.state.now()+61)
	check(not profile.life_statuses.has("grief") and profile.life_statuses.has("disability"),"timed status expires persistent disability remains")
	check(life.state.restore(life.state.snapshot()).is_empty(),"exploration snapshot validates")
	var schema = preload("res://scripts/life/ExplorationSchema.gd")
	check(schema.valid(life.exploration.data()),"strict exploration validation accepts legal ledger")
	var broken: Dictionary = life.exploration.data().duplicate(true)
	broken.resolved.append("dig")
	check(not schema.valid(broken),"duplicate reward receipt rejected")
	broken = life.exploration.data().duplicate(true)
	broken.stages.dig = 1
	check(not schema.valid(broken),"completed reward inconsistent stage rejected")
	broken = life.exploration.data().duplicate(true)
	broken.player.life_statuses.struck = {"severity":101,"started_at":0,"expires_at":10}
	check(not schema.valid(broken),"invalid severity rejected")
	broken.player.life_statuses.struck = {"severity":20,"started_at":NAN,"expires_at":10}
	check(not schema.valid(broken),"nonfinite status time rejected")
	for identifier in life.requests.STATUS_INFO:
		check(preload("res://scripts/life/StatusEffectsIcons.gd").texture(identifier)!=null,"status icon rendered: "+identifier)
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("ExplorationTest PASS")
	quit(0 if failures.is_empty() else 1)
