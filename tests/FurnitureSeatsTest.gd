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
	game.coins = 100
	game._v07_action("home_buy",{})
	game._v07_enter_home()
	var room = game.v07_home
	check(room.get("seats")!=null,"physical furniture seat service")
	if room.get("seats")!=null:
		room.configure([{"type":1,"x":400,"y":300,"rotation":0},{"type":2,"x":750,"y":300,"rotation":0},{"type":9,"x":900,"y":450,"rotation":0}],false)
		var guests := [{"id":0,"x":300,"y":500,"seated":false,"uniform":{}},{"id":1,"x":500,"y":500,"seated":false,"uniform":{}},{"id":2,"x":700,"y":500,"seated":false,"uniform":{}},{"id":3,"x":800,"y":500,"seated":false,"uniform":{}}]
		var assigned: Array = room.seats.assign(guests)
		check(room.seats.occupants.size()==3,"three furniture objects hold three visitors")
		check(assigned[0].seat_id!=assigned[1].seat_id,"no shared occupied seat")
		check(not assigned[3].seated,"overflow visitor stands")
		check(not room.seats.claim_player(0),"player cannot occupy NPC seat")
		var snapshot: Array = room.snapshot()
		check(snapshot[0].has("seat_id"),"seat identity saved with furniture")
		room.seats.assign([])
		check(room.seats.claim_player(0),"vacated seat available to player")
		room.seats.release_player()
		room.configure(snapshot,false)
		check(room.snapshot()[0].seat_id==snapshot[0].seat_id,"seat identity survives reload")
		assigned = room.seats.assign(guests)
		room.furniture.remove_at(0)
		assigned = room.seats.assign(guests)
		check(room.seats.occupants.size()==2,"removed sofa releases reservation")
		room.editing = true
		room.seats.assign(guests)
		check(room.seats.occupants.is_empty(),"editing releases NPC seats")
		room.editing = false
		room.seats.assign([{"id":0,"x":300,"y":500,"seated":false,"can_sit":false,"uniform":{}}])
		check(room.seats.occupants.is_empty(),"standing worship does not claim furniture")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("FurnitureSeatsTest PASS")
	quit(0 if failures.is_empty() else 1)
