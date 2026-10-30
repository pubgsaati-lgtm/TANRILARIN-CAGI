extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.coins = 100
	game._v07_action("home_buy",{})
	game._v07_enter_home()
	var room = game.v07_home
	room.set_process(false)
	var item := {"id":"test_lamp","studio_id":"test_lamp","asset":"res://assets/packs/dergah-kit/lantern.png","type":7,"x":600,"y":400,"width":80,"height":120,"angle":0,"rotation":0,"z":0,"flip_x":false,"flip_y":false,"solid":false,"collision":{"width":30,"height":30},"behavior":"decor"}
	room.configure([item],false)
	room.actor_position = Vector2(600,430)
	var ok: bool = room.nearest_item()==0
	room.seats.available()
	room.guest_route(room.ENTRY,Vector2(600,430))
	var nav_before = room.guest_nav_grid
	var seats_before: String = room.seats.signature
	room.material_lighting._process(0.3)
	var light_before: String = room.material_lighting.signature
	room.interact()
	room.seats.available()
	room.guest_route(room.ENTRY,Vector2(600,430))
	assert(room.guest_nav_grid==nav_before,"lamp switch must reuse AStar grid")
	assert(room.seats.signature==seats_before,"lamp switch must preserve seating")
	room.material_lighting._process(0.3)
	assert(room.material_lighting.signature==light_before,"lamp switch must preserve occluders")
	ok = ok and room.furniture[0].get("lamp_on",true)==false
	room.material_lighting._process(0.3)
	ok = ok and not room.material_lighting.effects[0].enabled
	var home_id: String = game.life.home_id
	game.life.state.data.properties[home_id] = JSON.parse_string(JSON.stringify(game.life.state.data.properties[home_id]))
	room.configure([item],false)
	ok = ok and room.furniture[0].get("lamp_on",true)==false
	room.actor_position = Vector2(600,430)
	room.interact()
	ok = ok and room.furniture[0].get("lamp_on",false)==true
	room.material_lighting._process(0.3)
	ok = ok and room.material_lighting.effects[0].enabled
	item.effect = {"kind":"light","x":10,"y":-20,"scale":1.0,"enabled":true}
	room.configure([item],false)
	room.actor_position = Vector2(600,430)
	room.interact()
	room.material_lighting._process(0.3)
	ok = ok and not room.material_lighting.effects[0].enabled
	room.interact()
	room.material_lighting._process(0.3)
	ok = ok and room.material_lighting.effects[0].enabled and room.material_lighting.effects[0].position==Vector2(610,380)
	game.free()
	if ok: print("InteriorLampInteractionTest PASS")
	else: push_error("Decorative lantern must toggle through E and retain its state on room reload")
	quit(0 if ok else 1)
