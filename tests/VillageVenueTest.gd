extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(value: bool, message: String) -> void:
	if not value: failures.append(message)
func run() -> void:
	var game=load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	await physics_frame
	game.set_process(false)
	game.life.set_process(false)
	game.player.set_physics_process(false)
	for person in game.villagers: person.set_process(false)
	var chapter=game.life.chapter
	var visits=game.life.visits
	game.minute=1140
	chapter.data().grain_stage=2
	chapter.data().evidence=true
	chapter.data().repair_stage=4
	chapter.data().mill_repaired=true
	chapter.data().feast_stage=2
	# Real routines and pathfinding, not teleported arrivals.
	game.visitor=null
	game.audience.clear()
	for identifier in [1,2,8]:
		var person=game.life.requests.npc(identifier)
		person.data.inside=false
		person.visible=true
		person.move_mode="routine"
		person.simulation_paused=false
		check(chapter.route(person),"evening route available "+str(identifier))
		for step in range(1800): person._process(1.0/30.0)
		check(chapter.present(person,chapter.INN_DOOR),"natural walk reaches inn "+str(identifier))
	game.player.position=chapter.INN_DOOR+Vector2(0,30)
	var target=game.life.INTERACTIONS.target(game.life)
	check(str(target.get("id"))=="karakuyu.native_han" and "Hana" in str(target.get("label","")),"native inn dormitory door target not hidden by host")
	check(visits.enter("karakuyu.inn").ok,"enter inn")
	check(chapter.room_people().size()>=3,"only arrived people projected inside")
	check(not game.life.properties.can_enter(game.life.home_id),"venue cannot impersonate player home")
	var room=visits.room
	check(room.walkable(Vector2(640,555)),"spawn walkable")
	check(room.walkable(Vector2(640,500)),"supper approach walkable")
	check(room.walkable(Vector2(875,430)),"host approach walkable")
	check(not room.walkable(Vector2(600,360)),"cannot walk through dining table")
	room.actor_position=Vector2(875,430)
	var host=game.life.requests.npc(8)
	game.life.state.data.known_people[str(host.data.uid)]=true
	chapter.room_person(8)
	check(game.life.quick.visible,"actual host click opens conversation")
	game.life.quick.hide()
	room.actor_position=Vector2(640,500)
	check(chapter.act("serve_feast").ok,"naturally arrived guests can finish feast")
	visits.close()
	game.minute=600
	game.player.position=chapter.MILL_DOOR+Vector2(0,30)
	check(str(game.life.INTERACTIONS.target(game.life).get("id"))=="karakuyu.mill","mill door selectable from approach")
	check(visits.enter("karakuyu.mill").ok,"enter mill")
	check(room.walkable(Vector2(440,430)) and room.walkable(Vector2(850,450)),"both mill stations reachable")
	check(not room.walkable(Vector2(850,350)),"mill machine collision")
	check(not chapter.room_near(host),"cannot talk to inn host from mill")
	visits.close()
	game.minute=1300
	check(not chapter.route(host),"inn host goes home after closing")
	game.life.regions.load_region("sile")
	check(not visits.doors.has("karakuyu.inn"),"venues do not leak to other region")
	check(not chapter.act("accept_grain",1).ok,"other-region identity cannot advance story")
	game.life.regions.load_region("karakuyu")
	check(visits.doors.has("karakuyu.inn") and chapter.data().feast_stage==3,"return travel preserves chapter")
	game.free()
	for failure in failures: push_error(failure)
	print("VILLAGE VENUE: "+str(failures.size())+" failures")
	quit(0 if failures.is_empty() else 1)
