extends SceneTree
# Godot 4.7.1: --headless --path . --script res://tests/InteriorNavigationCacheGodotSmoke.gd
const ROUTES = preload("res://scripts/life/BuildingInteriors.gd")
const HOME: Script = preload("res://scripts/V07Home.gd")

class FakeRoom:
	extends RefCounted
	var life = null
	var furniture: Array[Dictionary] = [{"id":"rug","type":7,"x":400.0,"y":350.0}]
	var guest_nav_grid: AStarGrid2D = null
	var guest_nav_signature: String = ""
	var checks: int = 0
	var current_floor := 0
	func interior_walls() -> Array: return []
	func building_kind() -> String:
		return "mescit"
	func walkable(_point: Vector2) -> bool:
		checks += 1
		return true

func _initialize() -> void:
	if not HOME.can_instantiate():
		push_error("FAIL: room script cannot parse")
		quit(1)
		return
	var room := FakeRoom.new()
	var first: PackedVector2Array = ROUTES.route(room,Vector2(640,565),Vector2(620,410))
	var first_checks: int = room.checks
	if first.is_empty() or first_checks < 900 or room.guest_nav_grid==null:
		push_error("FAIL: first room navigation graph was not built correctly")
		quit(1)
		return
	var second: PackedVector2Array = ROUTES.route(room,Vector2(640,565),Vector2(800,400))
	if second.is_empty() or room.checks!=first_checks:
		push_error("FAIL: every NPC should reuse the same compiled room navigation graph")
		quit(1)
		return
	room.furniture[0].x = 460.0
	var third: PackedVector2Array = ROUTES.route(room,Vector2(640,565),Vector2(800,400))
	if third.is_empty() or room.checks<=first_checks+900:
		push_error("FAIL: moving a furniture item must invalidate the cached navigation graph")
		quit(1)
		return
	print("INTERIOR NAV CACHE GODOT SMOKE PASS: first grid "+str(first_checks)+", reused 0 cells, layout edit rebuilt")
	quit(0)
