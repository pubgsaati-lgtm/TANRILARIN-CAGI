extends SceneTree
## Isolated launch safety regression: _process before _ready must be harmless.
## Full-world/material checks live in GraphicsMaterialsTest.
var failures: Array[String] = []
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	# Deliberately do not add it to the tree; _ready has not created HUD panels.
	game._process(0.016)
	if game.v08_panel != null:
		failures.append("Early UI unexpectedly exists")
	if not ResourceLoader.exists("res://assets/graphics/materials/stone_albedo_ao.png"):
		failures.append("Stone material missing after import")
	if not ResourceLoader.exists("res://assets/graphics/materials/wood_albedo_ao.png"):
		failures.append("Wood material missing after import")
	game.free()
	for failure in failures:
		push_error("Graphics launch: "+failure)
	if failures.is_empty():
		print("GraphicsLaunchGuardTest PASS")
	quit(0 if failures.is_empty() else 1)
