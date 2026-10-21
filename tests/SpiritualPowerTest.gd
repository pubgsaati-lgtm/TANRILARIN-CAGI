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
	life.knowledge.data().learned.append("miracle")
	life.state.data.known_people["karakuyu:0"] = true
	check(life.powers.has_method("load_rules"),"power rules configurable")
	if life.powers.has_method("load_rules"):
		check(life.powers.load_rules("res://content/living/powers.json"),"default rules load")
		var file := FileAccess.open("user://bad-powers.json",FileAccess.WRITE)
		file.store_string('{"schema_version":1,"rules":{"heal":{"ilahi":999}}}')
		file.close()
		check(not life.powers.load_rules("user://bad-powers.json"),"invalid rules rejected atomically")
	var person: Dictionary = game.villagers[0].data
	person.hp = 100
	person.life_statuses = {}
	life.effects.apply_effect(life.catalog.entries["spell.heal"],{"npc":0},life.state.now(),"player")
	check(life.powers.value("ilahi")==0,"healing healthy target grants no power")
	person.hp = 60
	life.effects.apply_effect(life.catalog.entries["spell.heal"],{"npc":0},life.state.now(),"player")
	check(life.powers.value("ilahi")>0,"effective healing grants power")
	var earned: int = life.powers.value("ilahi")
	person.hp = 50
	life.effects.apply_effect(life.catalog.entries["spell.heal"],{"npc":0},life.state.now(),"player")
	check(life.powers.value("ilahi")==earned,"repeated healing same target cannot farm")
	life.state.data.living.powers.ilahi = 80
	person.hp = 50
	life.effects.apply_effect(life.catalog.entries["spell.heal"],{"npc":0},life.state.now(),"player")
	check(int(person.hp)>75,"divine power strengthens healing")
	check(life.power_bars.size()==2,"both HUD bars exist")
	game._save_game()
	life.state.data.living.powers.ilahi = 0
	game._load_game()
	check(life.powers.value("ilahi")==80,"power survives actual save/load")
	check(not life.powers.reward("heal",str(game.villagers[0].data.uid)),"cooldown survives load")
	check(life.powers.has_method("miracle"),"rare disability healing")
	if life.powers.has_method("miracle"):
		var patient = game.villagers[0]
		patient.visible = true
		patient.move_mode = "routine"
		patient.position = game.player.position
		patient.data.trust = 70
		life.requests.add_status(patient.data,"disability",80,-1)
		game.coins = 500
		game.omens.rules.set_amount("core.herb",9)
		check(not life.powers.miracle(0).ok,"missing materials reject miracle")
		check(game.coins==500 and life.powers.value("ilahi")==80,"failed miracle no partial debit")
		game.omens.rules.set_amount("core.herb",10)
		check(life.powers.miracle(0).ok,"expensive miracle heals disability")
		check(not patient.data.life_statuses.has("disability"),"disability removed")
		check(game.coins==400 and life.economy.count("core.herb")==0 and life.powers.value("ilahi")==30,"miracle exact cost")
		check(not life.powers.miracle(0).ok,"miracle cannot repeat")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("SpiritualPowerTest PASS")
	quit(0 if failures.is_empty() else 1)
