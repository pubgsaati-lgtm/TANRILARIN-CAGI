extends SceneTree
# Run using Godot 4.7.1:
# Godot_v4.7.1-stable_win64_console.exe --headless --path . --script res://tests/WorshipScheduleGodotSmoke.gd

func _initialize() -> void:
	var worship = preload("res://scripts/life/Worship.gd").new()
	worship.catalog = preload("res://scripts/life/LifeCatalog.gd").new()
	if not worship.load_config("res://content/living/worship.json"):
		push_error("FAIL: worship.json could not be loaded")
		quit(1)
		return
	var expected: Array = [300,720,870,1065,1230]
	var config: Dictionary = worship.config
	if config.get("times",[]).map(func(value): return int(value)) != expected or int(config.get("duration",0))!=30 or int(config.get("ceremony_minutes",0))!=60:
		push_error("FAIL: five prayers must start 05:00,12:00,14:30,17:45,20:30 and last 30 min")
		quit(1)
		return
	for offset in config.get("season_offsets",[]):
		if int(offset)!=0:
			push_error("FAIL: exact times must not shift by season")
			quit(1)
			return
	var meeting: Dictionary = {"starts_at":0.0,"duration":30,"ceremony_minutes":60}
	if not is_equal_approx(worship.ceremony_clock(meeting,15.0),30.0) or not is_equal_approx(worship.ceremony_clock(meeting,30.0),60.0):
		push_error("FAIL: local 60-minute clock must correspond to 30 world minutes")
		quit(1)
		return
	print("WORSHIP GODOT CONFIG SMOKE PASS: five daily times / 60 local within 30 world minutes")
	quit(0)
