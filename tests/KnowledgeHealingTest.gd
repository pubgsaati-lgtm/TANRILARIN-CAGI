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
	if life.get("knowledge")==null or life.get("alchemy")==null:
		check(false,"New games need saved knowledge and herbal remedy services")
	else:
		var knowledge = life.knowledge
		knowledge.initialize_new_game()
		check(game.villagers.any(func(person): return int(person.data.get("education",{}).get("faith",0))>=20),"new village has an actual faith teacher")
		check(game.villagers.any(func(person): return int(person.data.get("education",{}).get("magic",0))>=20),"new village has an actual arcane teacher")
		check(knowledge.learned_spells().is_empty(),"new player knows zero supernatural spells")
		var before_mana: int = game.mana
		check(not life.effects.cast("spell.heal",{"npc":0},true).ok and game.mana==before_mana,"unknown spell blocked before payment")
		check(not life.operations.start("spell.rain",{},"delayed",true).ok,"unknown spell cannot bypass gate through delayed operation")
		check(not life.career.capability("politics").ok,"ordinary newcomer cannot use cult politics")
		check(life.career.capability("prayer").ok and life.career.capability("sermon").ok,"ordinary religious actions need no supernatural knowledge")
		game.coins = 500
		game._v07_action("home_buy",{})
		game._v07_enter_home()
		var shelf: Dictionary = {}
		for item in game.v07_home.furniture:
			if int(item.type)==6: shelf = item; break
		var shelf_id: String = life.library.shelf_id(shelf)
		game.v07_home.actor_position = Vector2(shelf.x,shelf.y)+Vector2(0,55)
		knowledge.seed_inherited_books(life.home_id,shelf_id)
		var copies: int = life.library.data().copies.size()
		knowledge.seed_inherited_books(life.home_id,shelf_id)
		check(life.library.data().copies.size()==copies,"inherited shelf seeding cannot duplicate books")
		for identifier in life.library.copies_at(life.home_id,shelf_id):
			var copy: Dictionary = life.library.data().copies[identifier]
			if int(copy.book) not in [91001,91002]: continue
			check(life.library.take(identifier).ok,"father book is physical and can be taken")
			var before_time: float = life.state.now()
			check(life.library.read_page(identifier,0).ok,"father book first page reads")
			check(life.state.now()>=before_time+5,"reading advances world time")
			if int(copy.book)==91001:
				check(not knowledge.knows("spell.heal"),"one page does not grant spell mastery")
				life.library.read_page(identifier,0)
				check(not knowledge.knows("spell.heal"),"rereading same page does not duplicate progress")
			for page in range(1,copy.pages.size()): life.library.read_page(identifier,page)
		check(knowledge.knows("spell.heal"),"complete father notes unlock basic spell")
		check(not knowledge.knows("spell.rain"),"basic study does not grant advanced magic")
		check(not knowledge.study("spell.rain",60).ok,"advanced spells require teacher guidance")
		check(life.alchemy.knows("herbal_tea"),"father herbal book teaches real recipe")
		game.omens.rules.set_amount("core.herb",10)
		game.omens.rules.set_amount("food.water",10)
		var bench: Dictionary = {"type":3,"x":640.0,"y":320.0,"rotation":0}
		game.v07_home.furniture.append(bench)
		game.v07_home.actor_position = Vector2(640,380)
		var before_herbs: int = life.economy.count("core.herb")
		var craft_time: float = life.state.now()
		check(life.alchemy.craft("herbal_tea").ok,"known recipe crafts at worktable")
		check(life.economy.count("core.herb")==before_herbs-2 and life.state.now()>=craft_time+20,"craft consumes ingredients and time")
		check(life.alchemy.count("herbal_tea")==1,"craft yields one remedy")
		game.inside_home = false
		var person = game.villagers[0]
		person.position = game.player.position+Vector2(20,0)
		person.visible = true
		person.move_mode = "idle"
		life.state.data.known_people[str(person.data.uid)] = true
		life.requests.add_status(person.data,"illness",20,-1)
		check(life.alchemy.apply("herbal_tea",int(person.data.id)).ok,"remedy treats appropriate nearby known person")
		check(not life.requests.has_status(person.data,"illness") and life.alchemy.count("herbal_tea")==0,"treatment removes condition and consumes remedy")
		check(not life.alchemy.apply("herbal_tea",int(person.data.id)).ok,"cannot repeat free treatment")
		game.omens.rules.set_amount("remedy.herbal_tea",1)
		life.requests.add_status(person.data,"wound",20,-1)
		check(not life.alchemy.apply("herbal_tea",int(person.data.id)).ok and life.alchemy.count("herbal_tea")==1,"wrong remedy cannot heal or consume inventory")
		life.requests.add_status(life.exploration.data().player,"illness",20,-1)
		check(life.alchemy.apply("herbal_tea",-1).ok,"player can treat own matching condition")
		check(not life.requests.has_status(life.exploration.data().player,"illness"),"self remedy changes player status")
		var instructor = game.villagers[5]
		instructor.position = game.player.position+Vector2(20,0)
		instructor.visible = true
		instructor.move_mode = "idle"
		instructor.data.trust = 60
		life.state.data.known_people[str(instructor.data.uid)] = true
		check(knowledge.teacher(int(instructor.data.id),"faith").ok,"qualified known teacher provides guidance")
		life.lessons.data().knowledge.faith = 15
		game.inside_home = true
		game.v07_home.actor_position = Vector2(640,380)
		game.omens.rules.set_amount("core.wax",5)
		check(knowledge.study("spell.rain",60).ok and not knowledge.knows("spell.rain"),"advanced study keeps partial progress without instant mastery")
		check(knowledge.study("spell.rain",60).ok and knowledge.knows("spell.rain"),"advanced mastery follows teacher knowledge and paid study")
		var saved: Dictionary = life.state.snapshot()
		var restored = load("res://scripts/life/LifeState.gd").new()
		check(restored.restore(saved).is_empty(),"knowledge and remedies save validates")
		life.powers.data().erase("knowledge")
		life.arcane.data().learned.append("mending.touch")
		check(knowledge.knows("spell.heal") and knowledge.knows("mending.touch"),"legacy migration preserves accessible and researched spells")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("KnowledgeHealingTest PASS")
	quit(0 if failures.is_empty() else 1)
