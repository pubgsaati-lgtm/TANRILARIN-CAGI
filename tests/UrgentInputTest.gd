extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)
func key(code: int) -> void:
	for pressed in [true,false]:
		var event := InputEventKey.new()
		event.keycode=code
		event.physical_keycode=code
		event.pressed=pressed
		root.push_input(event,true)
		await process_frame
func click(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position=point
	root.push_input(motion,true)
	await process_frame
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.position=point
		event.pressed=pressed
		root.push_input(event,true)
		await process_frame
func run() -> void:
	root.size=Vector2i(1280,720)
	var game=load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	await physics_frame
	game.set_process(false)
	game.life.set_process(false)
	game.player.set_physics_process(false)
	game.voice_enabled=false
	game.story_step=2
	for person in game.villagers:
		person.set_process(false)
		person.visible=false
	game.player.position=Vector2(1100,900)
	var person=game.villagers[0]
	person.visible=true
	person.move_mode="routine"
	person.data.inside=false
	person.position=game.player.position+Vector2(40,0)
	var camera: Camera2D = root.get_camera_2d()
	camera.position_smoothing_enabled=false
	camera.reset_smoothing()
	camera.force_update_scroll()
	game.life.sync_presentation()
	await process_frame
	await physics_frame
	# Push actual viewport mouse input at the sprite torso, not the person's API.
	person.visible=false
	await click(game.get_canvas_transform()*(person.position+Vector2(0,-24)))
	check(not game.life.quick.visible,"hidden NPC sprite must not open a conversation")
	person.visible=true
	person.position=game.player.position+Vector2(160,0)
	await click(game.get_canvas_transform()*(person.position+Vector2(0,-24)))
	check(not game.life.quick.visible,"far NPC click must require approaching first")
	person.position=game.player.position+Vector2(60,0)
	var wall := StaticBody2D.new()
	wall.collision_layer=2
	wall.collision_mask=0
	wall.position=game.player.position+Vector2(30,0)
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size=Vector2(8,80)
	shape.shape=rectangle
	wall.add_child(shape)
	game.world.add_child(wall)
	await physics_frame
	await process_frame
	check(not game.life.requests.nearby(person),"wall fixture must block interaction ray")
	await click(game.get_canvas_transform()*(person.position+Vector2(0,-24)))
	check(not game.life.quick.visible,"near NPC behind a wall must not open a conversation")
	wall.free()
	await physics_frame
	person.position=game.player.position+Vector2(40,0)
	check(game.life.requests.nearby(person),"near visible NPC fixture must have clear line of sight")
	await click(game.get_canvas_transform()*(person.position+Vector2(0,-24)))
	check(game.life.quick.visible and game.selected==person,"real sprite click must open the clicked nearby NPC")
	game.life.sync_presentation()
	await process_frame
	await process_frame
	var greet: Button=game.life.quick.content.get_child(2)
	await click(greet.get_global_rect().get_center())
	check(game.life.requests.known(person),"real mouse click must introduce villager through modal scrim")
	game.life.quick.hide()
	game.life.sync_presentation()
	game._update_all_ui()
	check(game.hud_chrome.get_node("FounderCard").is_visible_in_tree(),"healthy player's HUD must be visible")
	var before: float=game._absolute_minutes()
	var hp: int=game.player_hp
	await key(KEY_F4)
	check(is_equal_approx(game._absolute_minutes(),before) and game.player_hp==hp and not game.game_over,"F4 cannot advance time or kill player")
	game.free()
	for failure in failures: push_error(failure)
	print("UrgentInputTest: ",failures.size()," failures")
	quit(0 if failures.is_empty() else 1)
