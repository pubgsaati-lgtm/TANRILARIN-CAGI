extends SceneTree
# Run in Godot 4.7.1: --headless --path . --script res://tests/VillageThirtyGodotSmoke.gd
const GAME = preload("res://scripts/Game.gd")
const CHARACTER = preload("res://scripts/CharacterVisual.gd")
const REGIONS = preload("res://scripts/life/Regions.gd")
const POPULATION = preload("res://scripts/life/Population.gd")

func _initialize() -> void:
	if int(GAME.PRAYER_STRESS_VILLAGERS)!=10 or int(GAME.ORIGINAL_HOUSE_COUNT)!=10:
		push_error("FAIL: the normal village must host ten original residents only")
		quit(1)
		return
	var old_stress: Dictionary = {"id":12,"uid":"karakuyu:12","home_id":2,
		"residence":"karakuyu.home_2","household_id":"karakuyu.family_1"}
	var legacy_no_uid: Dictionary = old_stress.duplicate(true)
	legacy_no_uid.erase("uid")
	var real_migrant: Dictionary = old_stress.duplicate(true)
	real_migrant.household_id = "karakuyu.family_new_12"
	if not REGIONS.is_stress_only(old_stress,"karakuyu") or not REGIONS.is_stress_only(legacy_no_uid,"karakuyu") or REGIONS.is_stress_only(real_migrant,"karakuyu"):
		push_error("FAIL: stress-only NPC must archive, real migrant must remain untouched")
		quit(1)
		return
	if POPULATION.MIGRATION_PAUSED:
		push_error("FAIL: controlled migration trial was requested and should be enabled")
		quit(1)
		return
	if int(CHARACTER.direction(Vector2.UP))!=3:
		push_error("FAIL: qibla/mihrab-facing index should be 3 (up)")
		quit(1)
		return
	print("VILLAGE NORMAL GODOT SMOKE PASS: 10 residents, stress-only archive filter, migration paused, up-facing 3")
	quit(0)
