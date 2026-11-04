extends SceneTree
var failures=[]
func check(ok: bool,label: String):
	if not ok: failures.append(label)
func _initialize(): call_deferred("run")
func run():
	var game=load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false);game.life.set_process(false)
	var area=Rect2(1120,980,300,240)
	game.life.leisure.areas_override=[area]
	for person in game.villagers:
		person.set_process(false);person.simulation_paused=false
		person.data.inside=false;person.visible=true
		person.position=Vector2(1120+int(person.data.id)%5*55,900+int(person.data.id)/5*55)
		person.public_seat_requested=false
	for person in game.villagers:
		check(game.life.leisure.route(person),"social destination available")
		check(area.has_point(person.destination),"destination within drawn social area")
	for step in range(3000):
		for person in game.villagers: person._process(0.05)
	for person in game.villagers:
		check(person.position.distance_to(person.destination)<8,"arrives at social destination")
	game.life.leisure.tick(25)
	var worker=game.villagers[0]
	worker.go_to(worker.position,"work")
	check(game._sermon_person_busy(worker),"sermon cannot summon working NPC")
	var document={"schema_version":1,"regions":{"karakuyu":[],"sile":[]},"housing_zones":{"karakuyu":[{"id":"square","purpose":"social","x":1120,"y":980,"width":300,"height":240}]}}
	check(preload("res://scripts/life/WorldEditor.gd").valid(document),"social area schema")
	document.housing_zones.karakuyu[0].purpose="invalid"
	check(not preload("res://scripts/life/WorldEditor.gd").valid(document),"invalid purpose rejected")
	game.queue_free();await process_frame
	if failures.is_empty():print("SocialAreasTest PASS");quit(0)
	else:print(failures);quit(1)
