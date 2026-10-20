extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var path := "res://scripts/life/ActionVisual.gd"
	if not FileAccess.file_exists(path):
		push_error("visual action module missing")
		quit(1)
		return
	var visual = load(path).new()
	var actions := ["prayer","worship","sermon","grave","woodcutting","production"]
	for action in actions:
		if visual.pose(action,0.25)==visual.pose(action,0.75):
			push_error("animation must move: "+action)
			quit(1)
			return
	visual.free()
	print("ActionVisualTest PASS")
	quit(0)
