extends SceneTree
# Godot 4.7.1:
# godot --headless --path . --script res://tests/WorshipEarlyEntryGodotSmoke.gd
const GATHERINGS = preload("res://scripts/life/Gatherings.gd")
const LIFE = preload("res://scripts/life/LifeSystem.gd")
const WORSHIP = preload("res://scripts/life/Worship.gd")

func _initialize() -> void:
	var config_path: String = "res://content/living/worship.json"
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(config_path))
	if not data is Dictionary:
		push_error("FAIL: worship.json missing/invalid")
		quit(1)
		return
	var config: Dictionary = data
	if int(config.get("early_entry_minutes",0))!=30 or int(config.get("travel_lead_minutes",0))!=40:
		push_error("FAIL: worship window must approach at 40min, admit from 30min before start")
		quit(1)
		return
	if int(config.get("entry_interval_minutes",0))<2 or int(config.get("door_timeout_minutes",0))<5:
		push_error("FAIL: safe entrance intervals are missing")
		quit(1)
		return
	var service = GATHERINGS.new()
	var origin: Vector2 = Vector2(1200,650)
	var locations: Dictionary = {}
	for i in range(15):
		var spot: Vector2 = service.worship_queue_spot(origin,i)
		if spot.distance_to(origin)<65:
			push_error("FAIL: NPC queue overlaps actual doorway")
			quit(1)
			return
		var key: String = str(spot)
		if locations.has(key):
			push_error("FAIL: multiple waiting citizens assigned the same queue position")
			quit(1)
			return
		locations[key]=true
	print("WORSHIP EARLY GODOT SMOKE PASS: 40-minute approach, 30-minute pre-admission, 15 unique queue points")
	quit(0)
