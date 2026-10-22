extends SceneTree
# Windows Godot 4.7.1:
# godot --headless --path . --script res://tests/OutdoorNpcColliderGodotSmoke.gd
const NPC = preload("res://scripts/Villager.gd")
const PLAYER = preload("res://scripts/Player.gd")

func _initialize() -> void:
	var citizen = NPC.new()
	citizen.setup({"id":0,"uid":"karakuyu:0","name":"Test NPC","age":30,
		"job":"Oduncu","x":700.0,"y":600.0,"home_x":700.0,"home_y":600.0},0)
	if citizen.physical_body == null or citizen.physical_shape == null:
		push_error("FAIL: villagers must have actual physical blockers")
		quit(1)
		return
	if citizen.physical_body.collision_layer!=2 or citizen.physical_body.collision_mask!=0:
		push_error("FAIL: wrong collision layer for player-facing NPC body")
		quit(1)
		return
	var player = PLAYER.new()
	if not player is CharacterBody2D:
		push_error("FAIL: player must remain a real CharacterBody2D")
		quit(1)
		return
	print("OUTDOOR NPC COLLIDER GODOT SMOKE PASS: physical body configured for player layer 2")
	quit(0)
