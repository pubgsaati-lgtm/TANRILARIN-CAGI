extends SceneTree
## V0.4 Godot smoke test. Run from game root after first asset import:
## godot --headless --path . --script res://tests/SmokeV04.gd
const GAME := preload("res://scripts/Game.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var game = GAME.new()
	root.add_child(game)
	await process_frame
	if game.villagers.size() != 10:
		_fail("Expected exactly ten living villagers.")
		return
	var homes: Dictionary = {}
	for npc in game.villagers:
		var id: int = int(npc.data["id"])
		var door: Vector2 = game.world.home_door(id)
		var stored: Vector2 = Vector2(float(npc.data["home_x"]),float(npc.data["home_y"]))
		if door.distance_to(stored) > 1.0:
			_fail("Home address mismatch for NPC %d" % id)
			return
		if homes.has(str(door)):
			_fail("Two villagers share the same home address")
			return
		homes[str(door)] = true
		if not npc.path_solver.is_valid():
			_fail("Missing navigation route solver")
			return
	var ahmet = game.villagers[0]
	# This scenario follows a non-drinker; other villagers may visit the inn at 21:00.
	ahmet.data.likes_alcohol = false
	game._advance_time(180.0)
	if int(game.minute/60.0) != 11 or ahmet.move_mode != "work":
		_fail("Morning job schedule failed")
		return
	var previous_work: int = int(ahmet.data["work_units"])
	ahmet.position = ahmet.destination
	game._on_villager_worked(ahmet)
	if int(ahmet.data["work_units"]) <= previous_work:
		_fail("Work activity did not change NPC progress")
		return
	game._advance_time(600.0)
	if int(game.minute/60.0) != 21 or ahmet.move_mode != "home":
		_fail("Night home schedule failed")
		return
	ahmet.position = game.world.home_door(0)
	ahmet.return_inside_if_near_door()
	if not bool(ahmet.data["inside"]) or ahmet.visible:
		_fail("NPC failed to enter and disappear inside own house")
		return
	game._advance_time(600.0)
	if bool(ahmet.data["inside"]) or not ahmet.visible:
		_fail("NPC failed to leave home in the morning")
		return
	if not game.world.find_route(game.world.home_door(0),game.world.work_site("Oduncu")).size() > 1:
		_fail("AStar route missing between home and work")
		return
	print("V0.4 SMOKE PASS - 10 homes, unique addresses, route, work, night entry, morning exit")
	quit(0)

func _fail(reason: String) -> void:
	push_error("V0.4 SMOKE FAIL: " + reason)
	quit(1)
