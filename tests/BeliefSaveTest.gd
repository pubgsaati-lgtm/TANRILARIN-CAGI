extends SceneTree
var failures:Array[String]=[]
func _initialize() -> void: call_deferred("run")
func check(value:bool,message:String) -> void:
	if not value: failures.append(message)
func run() -> void:
	var game=load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false); game.life.set_process(false); game.player.set_physics_process(false)
	for person in game.villagers: person.set_process(false)
	game.cult_created=true
	game.life.doctrine.rule("Gece çıkma","curfew",true,22,7)
	game.life.dialogue.remember("karakuyu:1","aid","Yardımını hatırlıyorum.")
	game.life.exploration.clue("cave_map")
	game.life.requests.add_status(game.life.exploration.data().player,"struck",50,120)
	game.coins=47
	var layout:Array=game.home_items.duplicate(true)
	game._save_game()
	game.life.doctrine.data().rules.clear()
	game.life.dialogue.data().memory.clear()
	game.life.exploration.data().clues.clear()
	game.coins=0
	game._load_game()
	check(game.coins==47 and game.home_items==layout,"real disk save preserves mechanics and home")
	check(game.life.doctrine.data().rules.rule_1.start==22,"real disk rule hours")
	check(game.life.dialogue.data().memory["karakuyu:1"].size()==1,"real disk conversation memory")
	check("cave_map" in game.life.exploration.data().clues,"real disk discovery")
	check(game.life.exploration.data().player.life_statuses.has("struck"),"real disk status")
	var saved:Dictionary=game.SAVE_STORE.read(game.SAVE_PATH)
	for module in ["doctrine","dialogue","exploration"]: saved.life.living.erase(module)
	check(game.SAVE_STORE.write(game.SAVE_PATH,saved)==OK,"isolated legacy fixture write")
	game._load_game()
	check(game.life.doctrine.data().rules.is_empty() and game.life.dialogue.data().memory.is_empty() and game.life.exploration.data().clues.is_empty(),"optional modules default for older saves")
	check(game.coins==47 and game.home_items==layout,"legacy inventory and layout untouched")
	game.free()
	for failure in failures: push_error(failure)
	print("BELIEF SAVE: %d failures" % failures.size())
	quit(0 if failures.is_empty() else 1)
