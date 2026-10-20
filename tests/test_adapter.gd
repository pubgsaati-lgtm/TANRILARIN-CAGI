extends SceneTree
var failures := 0
class Host:
	extends CharacterBody2D
	var data := {"wardrobe": 3, "health": 79}
	var sermon_locked := true
class Visual:
	extends Node
	var motion := Vector2.ZERO
	var equipment := {}
	var action := ""
	func set_motion(v: Vector2, _running: bool) -> void: motion = v
	func set_equipment(value: Dictionary) -> void: equipment = value.duplicate(true)
	func play_action(value: String) -> void: action = value
class EnvironmentView:
	extends Node
	var hour := -1.0
	var weather := ""
	var season := -1
	func set_time(value: float) -> void: hour = value
	func set_weather(value: String) -> void: weather = value
	func set_season(value: int) -> void: season = value
func check(value: bool, message: String) -> void:
	if not value:
		push_error(message)
		failures += 1
func _initialize() -> void:
	var script = load("res://VISUAL_KIT/adapters/CharacterAdapter.gd")
	if script == null:
		check(false, "CharacterAdapter is required")
		quit(1)
		return
	var host := Host.new()
	host.velocity = Vector2(4, 8)
	host.position = Vector2(30, 40)
	var before := var_to_str([host.velocity, host.position, host.data, host.sermon_locked])
	var visual := Visual.new()
	var adapter = script.new()
	check(adapter.bind_host(host, visual), "host binds")
	adapter.sync_motion(false)
	adapter.present_action("attack")
	adapter.present_equipment({"armor":"iron_cuirass"})
	var requests := []
	adapter.action_requested.connect(func(action: String, _payload: Dictionary): requests.append(action))
	adapter.request_action("attack")
	check(requests == ["attack"], "request reaches host signal without presentation mutation")
	check(visual.motion == host.velocity and visual.action == "attack", "visual receives host observation/action")
	check(before == var_to_str([host.velocity, host.position, host.data, host.sermon_locked]), "adapter must never write host state")
	var inventory = load("res://VISUAL_KIT/adapters/InventoryAdapter.gd").new()
	check(inventory.project_wardrobe(3) == {"armor":"pilgrim_coat", "cape":"", "weapon":""}, "integer robe projects cosmetically")
	check(inventory.project_wardrobe(99).is_empty(), "unknown legacy robe stays unmapped")
	var state := {"wardrobe":2,"inventory":["book"],"health":80}
	var state_before := var_to_str(state)
	inventory.project_snapshot(state)
	check(var_to_str(state) == state_before, "inventory snapshot remains unchanged")
	check(inventory.project_equipment({"weapon":"unknown"}).weapon == "", "unknown equipment excluded")
	var environment = load("res://VISUAL_KIT/adapters/EnvironmentAdapter.gd").new()
	var view := EnvironmentView.new()
	environment.bind_view(view)
	environment.sync_snapshot({"minute":810.0,"day":181,"weather":"Kar"})
	check(view.hour == 13.5 and view.season == 2 and view.weather == "snow", "legacy clock/season/weather projection")
	environment.sync_snapshot({})
	check(view.hour == 13.5 and view.season == 2, "absent fields do not override presentation")
	adapter.free()
	visual.free()
	host.free()
	view.free()
	print("Adapter checks: ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)
