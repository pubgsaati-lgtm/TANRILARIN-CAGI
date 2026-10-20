extends SceneTree

const GAME = preload("res://scripts/Game.gd")
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	if not condition: failures.append(message)

func mouse(home: Control, point: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = point
	event.pressed = pressed
	home._gui_input(event)

func drag(home: Control, point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	home._gui_input(event)

func run() -> void:
	var game = GAME.new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.player.set_physics_process(false)
	game.voice_enabled = false
	game._v07_action("home_buy",{})
	await physics_frame
	await process_frame
	game.player.position = game.home_pos+Vector2(0,32)
	var collision = game.player.move_and_collide(Vector2(0,-100))
	check(collision != null,"Actual player collision missing at cottage facade")
	game._v07_enter_home()
	var home = game.v07_home
	home.set_process(false)
	home.toggle_edit()
	mouse(home,Vector2(560,415),true)
	check(int(home.furniture[home.selected].type) == 1,"Rug steals click from furniture drawn on top")
	mouse(home,Vector2(560,415),false)
	mouse(home,Vector2(300,260),true)
	drag(home,Vector2(360,270))
	mouse(home,Vector2(360,270),false)
	check(float(game.home_items[0].x) == 360.0,"Dragging did not persist layout")
	var before: Array = home.snapshot()
	mouse(home,Vector2(360,270),true)
	drag(home,Vector2(640,570))
	mouse(home,Vector2(640,570),false)
	check(home.snapshot() == before,"Furniture can block exit")
	home.selected = 0
	home._rotate_selected()
	check(int(home.furniture[0].rotation) == 1,"Rotation not saved")
	home.toggle_edit()
	game.fire_lit = true
	home.set_fire_lit(true)
	var layout: Array = home.snapshot()
	game._save_game()
	game.home_items.clear()
	game.fire_lit = false
	game._load_game()
	game._v07_enter_home()
	check(home.snapshot() == layout and home.fire_lit,"Save/load lost furnishings or stove")
	check(game.home_model.get_meta("property_id") == "karakuyu.founder_home","Property identity changed on load")
	check(game.world.roof_objects.count(game.home_model) == 1,"Load duplicated cottage")
	home.actor_position = Vector2(995,543)
	var interact := InputEventKey.new()
	interact.keycode = KEY_E
	interact.pressed = true
	home._input(interact)
	check(home.chest_open,"E key did not open nearby chest")
	home.configure([],false)
	game._save_game()
	game._load_game()
	game._v07_enter_home()
	check(home.snapshot().is_empty(),"Empty saved room was refurnished")
	home.actor_position = home.ENTRY
	home._input(interact)
	check(not game.inside_home and not home.visible,"E at door did not exit")
	game.queue_free()
	await process_frame
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("COTTAGE INTERACTION PASS: physics, editor input, door clearance, real save/load, E key")
	quit(0 if failures.is_empty() else 1)
