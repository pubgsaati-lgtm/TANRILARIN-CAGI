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
	game.coins = 500
	game._v07_action("home_buy",{})
	game._v07_enter_home()
	var life = game.life
	var room = game.v07_home
	var spec := {"id":"test_shelf","asset":"res://assets/packs/lodge-demo/kilim.png","x":640.0,"y":320.0,"width":130,"height":90,"angle":90,"z":2,"flip_x":true,"flip_y":false,"solid":true,"collision":{"width":100,"height":30},"behavior":"bookshelf"}
	check(life.interiors.valid(spec),"valid placement definition")
	var invalid_effect: Dictionary = spec.duplicate(true)
	invalid_effect.effect = {"kind":"invalid","x":0,"y":0,"scale":1,"enabled":true}
	check(not life.interiors.valid(invalid_effect),"reject invalid effect")
	var effects = load("res://scripts/life/InteriorEffects.gd")
	var fire_item := {"behavior":"fireplace","effect":{"kind":"fire","x":0,"y":20,"scale":1.0,"enabled":true}}
	check(not effects.active(fire_item,false),"extinguished fireplace has no flame")
	check(effects.active(fire_item,true),"lit fireplace has flame")
	fire_item.effect.enabled = false
	check(not effects.active(fire_item,true),"disabled effect stays off")
	var steam_item := {"behavior":"decor","effect":{"kind":"steam","x":0,"y":0,"scale":1.0,"enabled":true}}
	check(effects.active(steam_item,false),"independent steam effect enabled")
	life.interiors.rooms[life.home_id] = [spec]
	room.configure([],false)
	await process_frame
	check(room.furniture.size()==1 and int(room.furniture[0].type)==6,"PNG assigned actual shelf behavior")
	check(life.interiors.rect(room.furniture[0]).size.is_equal_approx(Vector2(30,100)),"rotated collision")
	room.actor_position = Vector2(640,380)
	game.books.append({"id":989,"title":"Raf testi","pages":["Bir fiziksel nüsha."],"copies":1})
	var minted: Dictionary = life.library.mint(989)
	check(life.library.deposit(minted.id,"test_shelf").ok,"studio shelf accepts physical copy")
	var duplicate_shelf: Dictionary = spec.duplicate(true)
	duplicate_shelf.id = "empty_copy"
	duplicate_shelf.x = 900
	life.interiors.rooms[life.home_id].append(duplicate_shelf)
	life.interiors.apply(room)
	check(life.library.shelf_count(life.home_id,"empty_copy")==0 and life.library.shelf_count(life.home_id,"test_shelf")==1,"copied shelf does not duplicate books")
	life.interiors.rooms[life.home_id].pop_back()
	life.interiors.apply(room)
	room.editing = true
	room.selected = 0
	room._remove_selected()
	check(room.furniture.size()==1,"populated shelf cannot be deleted")
	room.editing = false
	life.interiors.rooms[life.home_id][0].behavior = "decor"
	life.interiors.apply(room)
	check(int(room.furniture[0].type)==6,"populated shelf cannot change behavior")
	check(life.library.take(minted.id).ok,"protected shelf stays accessible")
	life.interiors.rooms[life.home_id][0].z = 3
	life.interiors.apply(room)
	check(int(room.furniture[0].type)==7,"empty shelf may change behavior")
	life.capture_home()
	check(load("res://scripts/life/LifeState.gd").new().restore(life.state.snapshot()).is_empty(),"studio layout save validates")
	room.furniture[0].effect = steam_item.effect
	life.capture_home()
	check(load("res://scripts/life/LifeState.gd").new().restore(life.state.snapshot()).is_empty(),"effect settings save validates")
	room.furniture[0].solid = true
	room.furniture[0].x = 640
	room.furniture[0].y = 560
	room.furniture[0].collision = {"width":400,"height":80}
	room.refresh_routes()
	check(room.route_warning.is_empty(),"floor rug remains walkable even with legacy solid metadata")
	# This test reuses a rug PNG as a shelf/obstacle fixture. Explicitly place
	# it on the object layer before asserting that its collision blocks entry.
	room.furniture[0].layer = "object"
	room.refresh_routes()
	check(not room.route_warning.is_empty(),"runtime warns about blocked entry")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("InteriorObjectsTest PASS")
	quit(0 if failures.is_empty() else 1)
