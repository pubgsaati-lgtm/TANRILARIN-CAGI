extends SceneTree
const EDITOR = preload("res://scripts/life/WorldEditor.gd")
const WORLD = preload("res://scripts/World.gd")
func _initialize() -> void:
	var world = WORLD.new()
	world.region_id = "karakuyu"
	world.authored_visual_overrides = {"decor.bench.0":{"hidden":true},"decor.market.0":{"hidden":true},"decor.lantern.0":{"hidden":true}}
	var valid: bool = EDITOR.valid_visual_overrides({"karakuyu":world.authored_visual_overrides})
	valid = valid and world._visual_hidden("decor.bench.0") and world._visual_hidden("decor.market.0")
	valid = valid and not world.public_seats().has(WORLD.PUBLIC_SEATS[0])
	valid = valid and world.public_seats().size()==WORLD.PUBLIC_SEATS.size()-1
	world.authored_visual_overrides.clear()
	valid = valid and world.public_seats().size()==WORLD.PUBLIC_SEATS.size()
	world.free()
	if not valid: push_error("Deleted decor must be accepted and removed from NPC seating")
	else: print("DecorRemovalTest PASS")
	quit(0 if valid else 1)
