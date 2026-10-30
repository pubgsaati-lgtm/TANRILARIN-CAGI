extends SceneTree
# Windows 10 / Godot 4.7.1:
# godot --headless --path . --script res://tests/IndoorNpcCollisionGodotSmoke.gd
const HOME = preload("res://scripts/V07Home.gd")
const NPC = preload("res://scripts/Villager.gd")

func _initialize() -> void:
	var room = HOME.new()
	room.actor_position = Vector2(400,400)
	room.guest_frame = [{"id":1,"x":428.0,"y":400.0}]
	room.guest_positions = {"1":Vector2(428,400)}
	if room.actor_clear(Vector2(418,400)):
		push_error("FAIL: player may walk into a standing villager")
		quit(1)
		return
	if not room.actor_clear(Vector2(365,400)):
		push_error("FAIL: player must walk freely away from a villager")
		quit(1)
		return
	room.actor_position = Vector2(420,400)
	if not room.actor_clear(Vector2(414,400)):
		push_error("FAIL: overlapped player must be able to escape")
		quit(1)
		return
	if room.guest_step_clear("1",Vector2(422,400)):
		push_error("FAIL: villager may step toward the player")
		quit(1)
		return
	if not room.guest_step_clear("1",Vector2(434,400)):
		push_error("FAIL: villager must escape existing overlap")
		quit(1)
		return
	var villager = NPC.new()
	if not villager is Node2D:
		push_error("FAIL: outdoor villager script failed to load")
		quit(1)
		return
	villager.free()
	room.free()
	print("INDOOR NPC COLLISION GODOT SMOKE PASS: stand-off and overlap escape")
	quit(0)
