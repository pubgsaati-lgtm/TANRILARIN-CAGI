extends SceneTree
var failures: Array = []
func check(ok: bool, label: String):
	if not ok: failures.append(label)
func _initialize(): call_deferred("run")
func run():
	var game=load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var leisure=load("res://scripts/life/VillageLeisure.gd").new()
	leisure.setup(game.life)
	var a=game.villagers[0]
	var b=game.villagers[1]
	a.data.employment="unemployed"
	b.data.employment="unemployed"
	check(leisure.route(a),"idle citizen gets leisure destination")
	check(leisure.route(b),"second citizen gets destination")
	check(a.destination!=b.destination,"seats are exclusive")
	check(a.public_seat_requested,"available bench reserved")
	var first=a.destination
	leisure.route(a)
	check(a.destination==first,"destination stable between routine updates")
	a.go_to(a.position+Vector2(100,0),"work")
	check(not a.public_seat_requested,"work releases seated state")
	a.go_to(first,"market")
	a.public_seat_requested=true
	a.go_to(a.position+Vector2(0,100),"worship")
	check(not a.public_seat_requested,"worship releases bench reservation")
	# An actual ten-person crossing, with user-hidden old benches respected.
	for person in game.villagers:
		person.set_process(false)
		person.position=Vector2(1120+int(person.data.id)%5*55,900+int(person.data.id)/5*55)
		person.data.inside=false
		person.visible=true
		person.public_seat_requested=false
	for person in game.villagers: leisure.route(person)
	for step in range(3600):
		for person in game.villagers: person._process(0.05)
	for person in game.villagers:
		check(person.position.distance_to(person.destination)<8,"reaches leisure target: "+str(person.data.id))
	var gait=load("res://scripts/visual/CharacterGait.gd")
	gait.settings_path="user://tempo-test.json"
	var file=FileAccess.open(gait.settings_path,FileAccess.WRITE)
	file.store_string('{"schema_version":1,"walk_multiplier":1.8,"animation_multiplier":0.5}')
	file.close()
	gait.next_settings_read=0
	check(is_equal_approx(gait.multiplier(),1.8),"walk speed preserved")
	check(is_equal_approx(gait.animation_multiplier(),0.5),"independent animation tempo")
	var animation=load("res://scripts/visual/FounderAnimation.gd").new()
	animation.step(0.4,false)
	check(is_equal_approx(animation.elapsed,0.2),"animation tempo scales visual time independently")
	check(load("res://scripts/visual/ItemArt.gd").texture("food.water")!=null,"water artwork loads")
	check(load("res://scripts/visual/ItemArt.gd").texture("core.herb")!=null,"herb artwork loads")
	game.queue_free()
	await process_frame
	if failures.is_empty(): print("PASS: VillageLeisureTest"); quit(0)
	else: print("FAIL: ",failures); quit(1)
