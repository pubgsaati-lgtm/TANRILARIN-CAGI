extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(value: bool, message: String) -> void:
	if not value: failures.append(message)
func run() -> void:
	root.size = Vector2i(1280,720)
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var map = game.life.village_map
	check(not map.visible,"map starts hidden")
	game.coins = 100
	game._v07_action("home_buy",{})
	var open_event := InputEventKey.new()
	open_event.keycode = KEY_M
	open_event.pressed = true
	root.push_input(open_event,true)
	await process_frame
	check(map.visible,"full map opens")
	var names := ""
	for entry in map.entries:
		names += str(entry.name)+" "
		check(map.map_rect().grow(1).has_point(map.world_to_map(entry.position)),"POI projects inside actual world bounds: "+str(entry.id))
		if game.life.visits.doors.has(entry.id):
			check(entry.position==game.life.visits.door_point(game.life.visits.doors[entry.id]),"marker matches live door: "+str(entry.id))
	for label in ["Kasap","Bakkal","Demirci","Han","Değirmen","Mezarlık","Evim"]:
		check(names.contains(label),"map includes "+label)
	check(map.world_to_map(Vector2.ZERO).is_equal_approx(map.map_rect().position),"map origin matches world origin")
	check(map.world_to_map(game.world.world_size).is_equal_approx(map.map_rect().end),"map includes full world extent")
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.pressed = true
	root.push_input(event,true)
	await process_frame
	check(not map.visible,"real Escape closes map")
	map.toggle()
	check(map.visible,"toggle reopens map")
	map.toggle()
	check(not map.visible,"toggle closes map")
	check(game.life.community.enable().ok,"settlement can support a real bakery")
	game.villagers[0].data.money = 100
	check(game.life.settlement.propose("karakuyu",0,"bakery").ok,"real bakery construction starts")
	var bakery: Dictionary = game.life.state.data.businesses.get("karakuyu.business_0",{})
	if not bakery.is_empty():
		game.life.settlement.advance(float(bakery.due)+1)
		game.life.visits.register_managed_shops()
		map.show_map()
		var bakery_found := false
		for entry in map.entries:
			if entry.id == "karakuyu.business_0":
				bakery_found = entry.name.contains("Fırın") and entry.position == Vector2(bakery.definition.x,bakery.definition.y)
		check(bakery_found,"constructed bakery appears at its real business door")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("VillageMapTest PASS: actual service locations, full world projection, owned home and real close input")
	quit(0 if failures.is_empty() else 1)
