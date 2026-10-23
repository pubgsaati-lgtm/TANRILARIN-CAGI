extends SceneTree
# Run: godot --headless --path . --script res://tests/WorshipDoorGodotSmoke.gd
const GATHERINGS = preload("res://scripts/life/Gatherings.gd")
const HOME: Script = preload("res://scripts/V07Home.gd")
const VILLAGER: Script = preload("res://scripts/Villager.gd")

func _initialize() -> void:
	var service = GATHERINGS.new()
	var door := Vector2(1200,650)
	var used: Dictionary = {}
	for identifier in range(15):
		var place: Vector2 = service.worship_queue_spot(door,identifier)
		if place.distance_to(door)<65.0:
			push_error("FAIL: citizen waiting in the E threshold")
			quit(1)
			return
		var key := str(place.x)+":"+str(place.y)
		if used.has(key):
			push_error("FAIL: exterior waiting positions overlap")
			quit(1)
			return
		used[key]=true
	if not HOME.can_instantiate() or not VILLAGER.can_instantiate():
		push_error("FAIL: indoor or outdoor actor script failed to parse")
		quit(1)
		return
	print("WORSHIP DOOR SMOKE PASS: 15 distinct queue positions and actor script imports")
	quit(0)
