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
	room.configure([{"type":2,"x":640,"y":380,"rotation":0}],false)
	room.actor_position = Vector2(640,420)
	room.guest_frame.clear()
	game.life.panel.hide()
	room.interact()
	var ok: bool = room.seated and room.founder_animation.clip=="sit_down" and not game.life.panel.visible
	room.move_actor(Vector2.RIGHT,0.1)
	ok = ok and room.seated and room.founder_animation.locked()
	room._process(10)
	ok = ok and room.founder_animation.clip=="chair_idle"
	room.interact()
	ok = ok and room.founder_animation.clip=="stand_up" and not room.seats.player_seat.is_empty()
	room._process(10)
	ok = ok and not room.seated and room.seats.player_seat.is_empty()
	room.configure([{"type":9,"x":640,"y":380,"rotation":0}],false)
	room.actor_position = Vector2(640,400)
	room.interact()
	ok = ok and room.founder_animation.clip=="floor_idle"
	room.move_actor(Vector2.RIGHT,0.1)
	ok = ok and not room.seated and room.seats.player_seat.is_empty()
	game.free()
	if ok: print("FounderHomeIntegrationTest PASS")
	else: push_error("Seat transitions must reserve/release the seat without opening inventory")
	quit(0 if ok else 1)
