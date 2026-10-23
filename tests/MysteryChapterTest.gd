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
	var mystery = preload("res://scripts/life/MysteryChapter.gd").new()
	mystery.setup(life)
	check(not mystery.enter_tomb().ok,"remote secret passage rejected")
	mystery.after_sleep(60)
	check(mystery.data().mode=="dream","sleep starts dream")
	check(not mystery.act("listen").ok,"dream choice requires walking")
	for i in range(20): mystery.step(Vector2.UP,0.1)
	check(mystery.act("listen").ok,"dream light reachable with movement")
	check(not mystery.act("follow").ok,"dream choice cannot be farmed")
	life.mystery_panel._leave()
	check(mystery.data().mode=="" and not paused,"dream exits safely")
	mystery.after_sleep(60)
	check(mystery.data().mode=="","same-day repeat dream blocked")
	game.player.position = Vector2(1250,1500)
	life.journey.begin()
	life.exploration.clue("cave_map")
	life.journey.data().x = 1400.0
	life.journey.data().y = 400.0
	life.exploration.enter_cave()
	life.exploration.cave().x = 640.0
	life.exploration.cave().y = 170.0
	life.exploration.choose("cave",4)
	check(mystery.enter_tomb().ok,"resolved cave opens physical passage")
	check(not mystery.act("tablet").ok,"tablet distance checked")
	for i in range(20): mystery.step(Vector2.UP,0.1)
	check(mystery.act("tablet").ok,"tablet provides sourced research")
	check(not mystery.leave().ok,"tomb exit requires return walk")
	game._save_game()
	mystery.data().tablet = false
	game._load_game()
	check(mystery.data().tablet and mystery.data().mode=="tomb","disk save preserves tablet and interior")
	for i in range(17): mystery.step(Vector2.RIGHT,0.1)
	check(mystery.act("expose").ok,"rational investigation resolves device")
	check(not mystery.act("expose").ok,"resolution cannot pay twice")
	for i in range(17): mystery.step(Vector2.LEFT,0.1)
	for i in range(20): mystery.step(Vector2.DOWN,0.1)
	check(mystery.leave().ok,"walk back to passage exits")
	check(preload("res://scripts/life/ExplorationSchema.gd").valid(life.exploration.data()),"extended save schema validates")
	var bad: Dictionary = mystery.data().duplicate(true)
	bad.x = NAN
	check(not preload("res://scripts/life/MysterySchema.gd").valid(bad),"invalid coordinates rejected")
	check(not mystery.valid_config({}),"malformed configuration rejected")
	# Test alternate branches from the pre-resolution state, not a repeatable player action.
	mystery.data().outcome = ""
	mystery._enter("tomb")
	mystery.data().x = 700.0
	mystery.data().y = 150.0
	game.omens.rules.set_amount("core.wax",0)
	check(not mystery.act("ritual").ok and mystery.data().outcome=="","no materials means no outcome")
	game.omens.rules.set_amount("core.wax",5)
	check(mystery.act("ritual").ok and mystery.data().outcome=="rumor","unprepared ritual produces rumor and fear")
	check(life.economy.count("core.wax")==3,"ritual spends configured materials")
	check(life.requests.learning_multiplier(life.exploration.data().player)<1,"bad ritual has real learning consequence")
	mystery.data().outcome = ""
	check(not mystery.act("prepare").ok,"preparation needs physical book")
	game.books.append({"id":987,"title":"Üç halka","pages":["Hatırla, hazırla, dinle."],"copies":1})
	check(life.library.mint(987).ok,"physical book minted through existing library")
	check(mystery.act("prepare").ok,"book and tablet unlock preparation")
	mystery.config.night_start = 0
	mystery.config.night_end = 23
	# Initial game day remains daytime, within the configured test window.
	var before: int = life.lessons.data().knowledge.get("faith",0)
	check(mystery.act("ritual").ok and mystery.data().outcome=="presence","prepared timed ritual encounters presence")
	check(life.lessons.data().knowledge.get("faith",0)==before+3,"presence grants existing knowledge currency")
	check(not mystery.act("ritual").ok and life.economy.count("core.wax")==1,"presence cannot be repeated")
	var ui = preload("res://scripts/life/MysteryPanel.gd").new()
	root.add_child(ui)
	ui.setup({"mystery":mystery,"game":game})
	ui.open_chapter()
	check(paused and ui.opened,"room UI pauses underlying simulation")
	mystery.data().x = 400.0
	mystery.data().y = 430.0
	ui._leave()
	check(not paused and not ui.opened,"room UI restores prior pause state on exit")
	ui.free()
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("MysteryChapterTest PASS")
	quit(0 if failures.is_empty() else 1)
