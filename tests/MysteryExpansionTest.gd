extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)
func at(mystery, point: Vector2) -> void:
	mystery.data().x = point.x
	mystery.data().y = point.y
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	game.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(game)
	await process_frame
	var life = game.life
	var mystery = life.mystery
	check(mystery.content.dreams.size()==6 and mystery.content.regions.size()==4 and mystery.content.encounters.size()==8 and mystery.content.rituals.size()==8,"all authored content loads")
	for index in range(6):
		game.day += 1
		mystery.after_sleep(60)
		check(mystery.data().mode=="dream","sleep enters dream "+str(index))
		check(mystery.expanded().dream_id==mystery.CONTENT.DREAMS[index],"rotating dream identity")
		var start: float = mystery.data().y
		for step in range(20): mystery.step(Vector2.UP,0.1)
		check(mystery.data().y<start and mystery.near(Vector2(400,100)),"dream has playable walk to choice")
		var choice: String = ["listen","follow","question"][index%3]
		check(mystery.act(choice).ok,"dream authored choice works")
		check(not mystery.act(choice).ok,"dream action cannot repeat")
		life.mystery_panel._leave()
	check(mystery.expanded().dreams.size()==6,"six dream outcomes persisted")
	var knowledge: Dictionary = life.lessons.data().knowledge.duplicate()
	game.day += 1
	mystery.after_sleep(60)
	at(mystery,Vector2(400,100))
	check(mystery.act("question").ok and life.lessons.data().knowledge==knowledge,"revisited dream narrative gives no extra reward")
	life.mystery_panel._leave()
	game.books.append({"id":987,"title":"Eski Semboller","pages":["Halka, güneş, dalga, yaprak, yıldız."],"copies":1})
	check(life.library.mint(987).ok,"research uses actual physical library book")
	for item in ["core.wax","core.chalk","core.herb","food.water","food.bread"]: game.omens.rules.set_amount(item,50)
	life.exploration.clue("cave_map")
	life.exploration.clue("treasure_map")
	life.exploration.clue("angel_mark")
	life.exploration.data().resolved.append("cave")
	life.journey.data().active = true
	for region in mystery.content.regions:
		mystery.data().mode = ""
		life.journey.data().x = 300
		life.journey.data().y = 900
		life.exploration.cave().inside = false
		check(not mystery.enter_region(region.id).ok,"remote regional entry rejected "+region.id)
		life.journey.data().x = life.exploration.SITES[region.site].x
		life.journey.data().y = life.exploration.SITES[region.site].y
		if region.site=="cave":
			life.exploration.cave().inside = true
			life.exploration.cave().x = 640
			life.exploration.cave().y = 170
		check(mystery.enter_region(region.id).ok,"physical entrance "+region.id)
		life.mystery_panel.open_chapter()
		check(life.mystery_panel.actions.get_child_count()>=7,"playable region UI controls")
		check(life.mystery_panel.portrait.visible and life.mystery_panel.portrait.texture is Texture2D,"matching imported encounter portrait loads for "+region.id)
		var expected_portrait: String = {"sanctum":"cin","barrow":"ruh","spring":"peri","observatory":"melek"}[region.id]
		check(life.mystery_panel.portrait.texture.resource_path.ends_with("encounter_"+expected_portrait+".png"),"correct encounter portrait category")
		for room_index in range(3):
			check(int(mystery.expanded().room)==room_index,"room progression")
			check(not mystery.act("tablet").ok,"evidence requires walking")
			for step in range(20): mystery.step(Vector2.UP,0.1)
			check(mystery.act("tablet").ok,"read authored room evidence")
			if region.id=="sanctum" and room_index==1:
				var saved_point := Vector2(mystery.data().x,mystery.data().y)
				game._save_game()
				mystery.expanded().room = 0
				mystery.data().x = 450
				game._load_game()
				check(mystery.data().mode=="region" and mystery.expanded().room==1 and Vector2(mystery.data().x,mystery.data().y)==saved_point,"mid-region disk save restores chamber and player position")
			if room_index<2:
				var event: Dictionary = mystery.encounter()
				check(not mystery.act("encounter:investigate").ok,"encounter distance checked")
				for step in range(17): mystery.step(Vector2.LEFT,0.1)
				check(mystery.act("encounter:investigate").ok,"distinct supernatural/rational encounter resolves "+event.id)
				check(not mystery.act("encounter:investigate").ok,"encounter reward once")
				for step in range(17): mystery.step(Vector2.RIGHT,0.1)
				check(mystery.travel_room(1).ok,"next chamber unlocks after evidence")
		for ritual in mystery.region_rituals():
			check(mystery.act("select:"+ritual.id).ok,"ritual selectable")
			at(mystery,Vector2(700,150))
			game.minute = int(ritual.start)*60
			mystery.data().fear = 0
			check(mystery.act("prepare").ok,"separate preparation "+ritual.id)
			check(not mystery.act("prepare").ok,"preparation cannot farm time reward")
			game.climate.rain = 0.7 if ritual.weather=="rain" else 0.0
			game.climate.snowfall = 0.0
			var before: int = life.economy.count(ritual.item)
			check(mystery.act("symbol:"+ritual.symbol).ok and mystery.expanded().rituals.get(ritual.id)=="success","ritual actual conditions grant success "+ritual.id)
			check(life.economy.count(ritual.item)==before-int(ritual.amount),"configured materials consumed exactly")
			check(not mystery.act("symbol:"+ritual.symbol).ok and life.economy.count(ritual.item)==before-int(ritual.amount),"no repeat ritual reward or charge")
		at(mystery,Vector2(400,430))
		check(mystery.travel_room(-1).ok and int(mystery.expanded().room)==1,"return route to previous chamber")
		at(mystery,Vector2(400,430))
		life.mystery_panel._leave()
		check(mystery.data().mode=="" and not paused,"safe regional exit restores game")
	check(mystery.expanded().evidence.size()==12 and mystery.expanded().encounters.size()==8 and mystery.expanded().rituals.size()==8,"twelve rooms/eight encounters/eight rituals completed")
	check(preload("res://scripts/life/MysterySchema.gd").valid(mystery.data()),"complete expansion ledger validates")
	game._save_game()
	mystery.expanded().rituals.clear()
	game._load_game()
	check(mystery.expanded().rituals.size()==8 and mystery.expanded().dreams.size()==6,"disk save restores per-content outcomes")
	# A fresh ritual attempt with missing conditions must fail and cannot pay knowledge.
	mystery._enter("region")
	mystery.expanded().region = "observatory"
	mystery.expanded().room = 2
	mystery.expanded().selected = "dawn_lens"
	mystery.expanded().rituals.erase("dawn_lens")
	mystery.expanded().preparation.erase("dawn_lens")
	at(mystery,Vector2(700,150))
	game.minute = 22*60
	knowledge = life.lessons.data().knowledge.duplicate()
	check(mystery.act("symbol:wave").ok and mystery.expanded().rituals.dawn_lens=="failure","wrong symbol/time/preparation records failure")
	check(life.lessons.data().knowledge==knowledge and mystery.data().fear>0,"failed ritual costs fear and gives no knowledge")
	mystery.expanded().rituals.erase("dawn_lens")
	mystery.expanded().preparation.dawn_lens = 10
	game.minute = 6*60
	mystery.data().fear = 100
	check("korku" in mystery.act("symbol:sun").reason,"saturated fear correctly explains sole failed condition")
	mystery.expanded().region = "spring"
	mystery.expanded().selected = "rain_wave"
	mystery.expanded().rituals.erase("rain_wave")
	mystery.expanded().preparation.rain_wave = 20
	mystery.data().fear = 0
	game.climate.rain = 0
	check("hava" in mystery.act("symbol:wave").reason,"rain ritual rejects otherwise prepared dry-weather attempt")
	var saved_outcomes: Dictionary = mystery.expanded().rituals.duplicate()
	var saved_content: Dictionary = mystery.content
	mystery.content = {}
	life.mystery_panel.open_chapter()
	check(mystery.data().mode=="" and mystery.expanded().rituals==saved_outcomes,"invalid edited catalog safely exits resumed region without losing receipts")
	life.mystery_panel._leave()
	mystery.content = saved_content
	var malformed: Dictionary = mystery.data().duplicate(true)
	malformed.expanded.room = 99
	check(not preload("res://scripts/life/MysterySchema.gd").valid(malformed),"invalid saved chamber rejected")
	game.free()
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("MysteryExpansionTest PASS")
	quit(0 if failures.is_empty() else 1)
