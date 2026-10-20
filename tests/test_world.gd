extends SceneTree

var failures: Array[String] = []

func check(value: bool, message: String) -> void:
	if not value:
		failures.append(message)
		push_error(message)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var path := "res://VISUAL_KIT/world/Environment.gd"
	check(ResourceLoader.exists(path), "Environment module is required")
	if not failures.is_empty():
		quit(1)
		return
	var climate: Node = load(path).new()
	root.add_child(climate)
	climate.set_time(26.0)
	check(is_equal_approx(climate.hour, 2.0), "Clock wraps safely")
	climate.set_weather("storm")
	check(climate.weather == "storm" and climate.wetness > 0.0, "Storm wets terrain")
	climate.set_weather("invalid")
	check(climate.weather == "storm", "Invalid weather preserves last valid state")
	climate.set_season(3)
	check(climate.snow_amount > 0.0, "Winter accumulates visible snow")
	climate.set_indoor(true)
	check(not climate.rain.emitting and not climate.snow.emitting, "Interior excludes precipitation")
	check(not climate.rain.visible and not climate.snow.visible, "Existing particles cannot leak indoors")
	climate.set_indoor(false)
	climate.set_weather("snow")
	check(climate.snow.emitting, "Snow particles active outdoors")
	check(ResourceLoader.exists("res://demo/Demo.tscn"), "Playable demo scene exists")
	climate.queue_free()
	await process_frame
	print("WORLD_TESTS: ", "PASS" if failures.is_empty() else failures)
	quit(0 if failures.is_empty() else 1)
