extends SceneTree
## V0.6 headless regression test, no saved game is overwritten.
const CLIMATE = preload("res://scripts/ClimateController.gd")
const DAY_NIGHT = preload("res://scripts/DayNightController.gd")
const GAME = preload("res://scripts/Game.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var high_noon: Dictionary = DAY_NIGHT.sample(12.0,"Yaz",0.0)
	var dark_night: Dictionary = DAY_NIGHT.sample(1.0,"Yaz",0.0)
	if (high_noon["tint"] as Color).r <= (dark_night["tint"] as Color).r:
		_fail("Daylight does not differ from night")
		return
	if float(DAY_NIGHT.sample(1.0,"Yaz",0.0)["lamps"]) < 0.9:
		_fail("Night lights were not enabled")
		return
	if float(DAY_NIGHT.sample(12.0,"Yaz",0.0)["sunrise"]) >= float(DAY_NIGHT.sample(12.0,"Kış",0.0)["sunrise"]):
		_fail("Summer sunrise should be earlier")
		return
	var storm = CLIMATE.new()
	storm.initialize(20,"Sonbahar","Fırtına")
	storm.advance(240.0,20,"Sonbahar","Fırtına")
	var storm_snapshot: Dictionary = storm.snapshot()
	if float(storm_snapshot["rain"]) < 0.7 or float(storm_snapshot["wind"]) < 0.7:
		_fail("Storm needs strong rain and wind")
		return
	if float(storm_snapshot["wetness"]) < 0.3:
		_fail("Rain did not soak the ground")
		return
	var saved = CLIMATE.new()
	saved.restore(storm_snapshot,20,"Sonbahar","Fırtına")
	if absf(float(saved.snapshot()["wetness"])-float(storm_snapshot["wetness"])) > 0.0001:
		_fail("Climate save/restore lost wetness")
		return
	saved.advance(720.0,21,"Sonbahar","Açık")
	if float(saved.snapshot()["wetness"]) >= float(storm_snapshot["wetness"]):
		_fail("Ground did not dry after the rain")
		return
	var winter = CLIMATE.new()
	winter.initialize(305,"Kış","Kar")
	winter.advance(360.0,305,"Kış","Kar")
	var snow_depth: float = float(winter.snapshot()["snow_cover"])
	if snow_depth < 0.25:
		_fail("Snow did not accumulate")
		return
	winter.advance(540.0,306,"Yaz","Açık")
	if float(winter.snapshot()["snow_cover"]) >= snow_depth:
		_fail("Snow did not melt when warm")
		return
	var one = CLIMATE.new()
	var two = CLIMATE.new()
	one.initialize(20,"Sonbahar","Yağmurlu")
	two.initialize(20,"Sonbahar","Yağmurlu")
	one.advance(360.0,20,"Sonbahar","Yağmurlu")
	for i in range(6):
		two.advance(60.0,20,"Sonbahar","Yağmurlu")
	if absf(float(one.snapshot()["wetness"])-float(two.snapshot()["wetness"])) > 0.001:
		_fail("Hourly versus full-time simulation diverged")
		return
	var game = GAME.new()
	root.add_child(game)
	await process_frame
	if game.climate == null or game.world.foliage == null or game.weather_overlay == null:
		_fail("World climate, foliage or weather FX not connected")
		return
	if game.villagers.size() != 10:
		_fail("V0.4 living villagers unexpectedly changed")
		return
	var before: Color = game.world.get_node("WorldColor").color
	game._advance_time(600.0)
	var after: Color = game.world.get_node("WorldColor").color
	if before.is_equal_approx(after):
		_fail("Day/night modulate failed to change with time")
		return
	print("V0.6 SMOKE PASS: time, sunset, seasonal sunrise, storm, wet/dry, snow/melt, save, foliage")
	quit(0)

func _fail(reason: String) -> void:
	push_error("V0.6 SMOKE FAIL: "+reason)
	quit(1)
