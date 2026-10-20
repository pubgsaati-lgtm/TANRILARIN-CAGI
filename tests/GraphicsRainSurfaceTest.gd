extends SceneTree
## Vary rain & night presentation only, never gameplay saves or map navigation.
var failures: Array[String] = []
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var decoration = load("res://scripts/VillageDecor.gd").new()
	root.add_child(decoration)
	decoration.set_surface_state(0.8,0.0,"Sonbahar")
	decoration.set_night_factor(0.9)
	if absf(decoration.wetness-0.8) > 0.001 or absf(decoration.night_factor-0.9)>0.001:
		failures.append("Wet-night visual values did not connect")
	decoration.set_surface_state(0.0,0.0,"Sonbahar")
	if decoration.wetness > 0.001:
		failures.append("Visual wetness did not clear")
	var overlay = load("res://scripts/WeatherFX.gd").new()
	root.add_child(overlay)
	if overlay.impact_points.size() < 45:
		failures.append("Rain splash point population missing")
	overlay.set_climate({"rain":0.9,"wind":0.4,"clouds":0.7},22.0)
	if float(overlay.climate.get("rain",0.0)) < 0.89:
		failures.append("Weather overlay did not accept rain")
	overlay.queue_free()
	decoration.queue_free()
	await process_frame
	for failure in failures:
		push_error("GraphicsRainSurfaceTest: "+failure)
	print("GraphicsRainSurfaceTest " + ("PASS" if failures.is_empty() else "FAIL"))
	quit(0 if failures.is_empty() else 1)
