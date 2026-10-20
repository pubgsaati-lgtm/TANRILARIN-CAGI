extends SceneTree

var failures: Array[String] = []

func _initialize() -> void: call_deferred("run")

func check(value: bool, message: String) -> void:
	if not value: failures.append(message)

func key(code: int) -> void:
	for pressed in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		root.push_input(event,true)
		await process_frame

func find_button(node: Node, caption: String) -> Button:
	if node is Button and node.text.contains(caption): return node
	for child in node.get_children():
		var found := find_button(child,caption)
		if found != null: return found
	return null

func click(control: Control) -> void:
	var point := control.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion,true)
	await process_frame
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.pressed = pressed
		root.push_input(event,true)
		await process_frame

func run() -> void:
	root.size = Vector2i(1280,720)
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.voice_enabled = false
	game.coins = 100
	game._v07_action("home_buy",{})
	game._v07_enter_home()
	await process_frame
	await key(KEY_J)
	check(game.v08_panel.visible,"real J opens journal while inside home")
	await key(KEY_ESCAPE)
	check(not game.v08_panel.visible and game.inside_home and game.v07_home.visible,"Escape closes journal and restores home without exiting")
	await key(KEY_F)
	check(game.v07_home.editing,"home input resumes after journal closes")
	await key(KEY_F)
	check(not game.v07_home.editing,"home edit mode toggles back normally")
	await key(KEY_I)
	check(game.life.panel.visible and game.life.panel.page=="inventory","real I opens inventory while inside home")
	await key(KEY_ESCAPE)
	check(not game.life.panel.visible and game.inside_home and game.v07_home.visible,"Escape closes inventory and keeps home active")
	await key(KEY_B)
	check(game.v07_hub.visible,"real B opens books while inside home")
	game._close_v07()
	game.v07_home.actor_position = Vector2(670,420)
	await process_frame
	check(game.v07_home.walkable(game.v07_home.actor_position),"desk interaction point is physically walkable")
	check(game.life.activities.at_desk(),"physical desk satisfies writing requirement")
	check(game.v07_home.use_button.text.contains("Yaz"),"table offers writing instead of resting")
	await key(KEY_E)
	check(game.life.quick.visible,"real E opens desk choices")
	var write := find_button(game.life.quick,"Kitap yaz")
	check(write != null,"desk menu includes writing")
	if write != null:
		await click(write)
		check(game.v07_hub.visible,"real mouse opens writing editor from desk")
		game.v07_hub.book_title.text = "Masa Denemesi"
		game.v07_hub.page_left.text = "Merhamet birlik ve umut insanları bir araya getirir. ".repeat(6)
		game.v07_hub.page_right.text = ""
		var finish := find_button(game.v07_hub,"ESERİ TAMAMLA")
		check(finish != null,"editor finish button exists")
		if finish != null: await click(finish)
		check(game.life.activities.active() and game.books.is_empty(),"real submit starts physical writing without instant completion")
		game._advance_time(60)
		check(game.books.size()==1 and not game.life.activities.active(),"writing completes after time at actual desk")
	game._close_v07()
	game.life.quick.hide()
	game.v07_home.actor_position = Vector2(670,420)
	game.life.visits.active_id = "karakuyu.inn"
	check(not game.life.activities.at_desk(),"visited venue cannot use stale home desk position")
	game.life.visits.active_id = ""
	game.v07_home.actor_position = game.v07_home.ENTRY
	check(not game.life.activities.at_desk(),"entry cannot bypass physical desk requirement")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("HomeBookInputTest PASS: real J/I/B/E, modal restoration, mouse writing and physical completion")
	quit(0 if failures.is_empty() else 1)
