extends SceneTree
# Run in Godot 4.7.1: --headless --path . --script res://tests/VillageThirtyGodotSmoke.gd
const GAME = preload("res://scripts/Game.gd")
const CHARACTER = preload("res://scripts/CharacterVisual.gd")

func _initialize() -> void:
	if int(GAME.PRAYER_STRESS_VILLAGERS)!=30 or int(GAME.ORIGINAL_HOUSE_COUNT)!=10:
		push_error("FAIL: the stress village should host 30 residents in 10 original households")
		quit(1)
		return
	if int(CHARACTER.direction(Vector2.UP))!=3:
		push_error("FAIL: qibla/mihrab-facing index should be 3 (up)")
		quit(1)
		return
	print("VILLAGE 30 GODOT SMOKE PASS: 30 residents, 10 houses, up-facing index 3")
	quit(0)
