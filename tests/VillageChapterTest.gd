extends SceneTree
var failures: Array[String] = []
var game
func _initialize() -> void: call_deferred("run")
func check(value: bool, message: String) -> void:
	if not value: failures.append(message)
func face(identifier: int) -> void:
	game.life.visits.close()
	var person = game.life.requests.npc(identifier)
	game.player.position = Vector2(1250,900)
	person.position = game.player.position+Vector2(20,0)
	person.visible = true
	person.data.inside = false
	person.move_mode = "routine"
	game.life.state.data.known_people[str(person.data.uid)] = true
func venue(identifier: String, point: Vector2) -> void:
	game.life.visits.close()
	game.player.position = game.life.visits.door_point(game.life.visits.doors[identifier])
	check(game.life.visits.enter(identifier).ok,"venue entry "+identifier)
	game.life.visits.room.actor_position = point
func run() -> void:
	game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	await physics_frame
	game.set_process(false)
	game.life.set_process(false)
	game.player.set_physics_process(false)
	for person in game.villagers: person.set_process(false)
	game.minute = 600
	var chapter = game.life.get("chapter")
	check(chapter!=null,"village chapter service exists")
	if chapter!=null:
		check(not chapter.act("accept_grain",1).ok,"cannot start remotely or unknown")
		face(1)
		check(chapter.act("accept_grain",1).ok,"Leyla starts grain story")
		check(not chapter.act("repair_mill").ok,"cannot repair remotely")
		venue("karakuyu.mill",Vector2(640,555))
		check(not chapter.act("inspect_ledger").ok,"inspection requires actual station proximity")
		game.life.visits.room.actor_position = Vector2(440,440)
		check(chapter.act("inspect_ledger").ok,"inspect delivery evidence in mill")
		face(1)
		check(chapter.act("report_grain",1).ok,"return concrete evidence to Leyla")
		face(2)
		check(chapter.act("ask_repair",2).ok,"Ilyas discusses repair")
		game.wood=0
		game.stone=0
		game.coins=0
		check(not chapter.act("fund_repair",2).ok,"cannot fund with insufficient gold")
		game.wood=4
		game.stone=3
		check(chapter.act("supply_repair",2).ok,"materials accepted exactly once")
		check(game.wood==1 and game.stone==1,"exact material cost")
		check(not chapter.act("supply_repair",2).ok,"no duplicate material charge")
		check(not chapter.act("collect_gear",2).ok,"repair requires preparation time")
		chapter.data().ready_at = game.life.state.now()
		check(chapter.act("collect_gear",2).ok,"prepared gear collected face to face")
		venue("karakuyu.mill",Vector2(850,450))
		check(chapter.act("repair_mill").ok,"gear repairs real mill")
		check(not chapter.act("repair_mill").ok,"mill repair cannot repeat")
		face(1)
		check(chapter.act("finish_grain",1).ok,"Leyla story concludes")
		var bread: int = game.life.economy.count("food.bread")
		check(not chapter.act("finish_grain",1).ok,"no duplicate farmer reward")
		check(game.life.economy.count("food.bread")==bread,"reward inventory stable")
		face(2)
		check(chapter.act("finish_repair",2).ok,"Ilyas story concludes")
		face(8)
		check(chapter.act("accept_feast",8).ok,"Emre starts shared table")
		game.coins=20
		check(chapter.act("fund_feast",8).ok,"fund shared table")
		check(game.coins==14,"feast has real cost")
		check(not chapter.act("fund_feast",8).ok,"feast funding idempotent")
		venue("karakuyu.inn",Vector2(640,500))
		check(not chapter.act("serve_feast").ok,"no morning feast")
		game.minute=1140
		check(not chapter.act("serve_feast").ok,"absent host and guests cannot feast")
		for id in [8,1,2]:
			var person=game.life.requests.npc(id)
			person.position=chapter.INN_DOOR
			person.visible=true
			person.data.inside=false
			person.move_mode="routine"
		check(chapter.act("serve_feast").ok,"actual evening gathering completes")
		check(not chapter.act("serve_feast").ok,"feast rewards exactly once")
		var saved: Dictionary = game.life.state.snapshot()
		check(game.life.state.restore(saved).is_empty(),"chapter save roundtrip")
		check(chapter.data().feast_stage==3 and chapter.data().mill_repaired,"progress survives restore")
		check(not chapter.act("serve_feast").ok,"reload cannot duplicate reward")
		var malformed: Dictionary = saved.duplicate(true)
		malformed.living.village_chapter.feast_stage=99
		check(not game.life.state.restore(malformed).is_empty(),"reject malformed chapter stage atomically")
		check(chapter.data().feast_stage==3,"invalid save preserves live progress")
		game.life.visits.close()
		game.minute=1300
		game.player.position=chapter.INN_DOOR
		check(not game.life.visits.enter("karakuyu.inn").ok,"inn closes at night")
	game.free()
	for failure in failures: push_error(failure)
	print("VILLAGE CHAPTER: "+str(failures.size())+" failures")
	quit(0 if failures.is_empty() else 1)
