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
	var success: bool = room.get("guest_sitting")!=null
	if success:
		room.configure([{"type":9,"x":700,"y":400,"rotation":0}],false)
		var person = game.villagers[0]
		person.data.merge({"dead":false,"follower":true,"loyalty":80,"escort_mode":"follow","escort_region":"karakuyu","escort_home":game.life.home_id,"gathering_venue":game.life.home_id},true)
		var guests: Array = game.life.gatherings.guests()
		var guest: Dictionary = guests[0]
		room.guest_positions["0"] = Vector2(guest.x,guest.y)
		room._process(0.05)
		success = float(room.guest_sitting.get("0",0))>0 and float(room.guest_sitting.get("0",0))<1
		for index in range(10): room._process(0.05)
		success = success and is_equal_approx(float(room.guest_sitting.get("0",0)),1.0) and room.guest_positions["0"].distance_to(Vector2(guest.x,guest.y))<1
	game.free()
	if success: print("SeatTransitionTest PASS")
	else: push_error("seating must blend over time")
	quit(0 if success else 1)
