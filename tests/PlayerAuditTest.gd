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
	game.life.open("inventory")
	game.life.sync_presentation()
	await process_frame
	var category = game.life.panel.categories.get_child(3)
	var position: Vector2 = category.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = position
	root.push_input(motion,true)
	await process_frame
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = position
		event.pressed = pressed
		root.push_input(event,true)
		await process_frame
	check(game.life.panel.page=="faith_books","real mouse click reaches category through scrim")
	game.life.panel.open_page("spells")
	for control in game.life.panel.body.get_children():
		if control is Button:
			check(not control.text.contains(str(game.villagers[0].data.name)),"spell page does not reveal stranger name")
	game.life.panel.notice.text = "Eski işlem"
	game.life.panel.open_page("inventory")
	check(game.life.panel.notice.text.is_empty(),"navigation clears unrelated warning")
	game.life.close()
	var official = game.life.requests.npc(game.life.career.official())
	official.position = game.player.position
	official.visible = true
	official.move_mode = "routine"
	check(not game.life.career.accept(int(official.data.id)).ok,"new player cannot instantly become imam")
	check(game.life.career.data().contract.is_empty(),"rejected application cannot create contract")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("PlayerAuditTest PASS")
	quit(0 if failures.is_empty() else 1)
