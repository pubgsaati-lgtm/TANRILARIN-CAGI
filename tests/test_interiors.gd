extends SceneTree
var failures := 0
func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1
func _initialize() -> void:
	var script = load("res://VISUAL_KIT/world/interiors/InteriorFactory.gd")
	if script == null:
		check(false, "InteriorFactory missing")
		quit(1)
		return
	var factory = script.new()
	var signatures := []
	for kind in ["inn","chapel","lodge","cottage","merchant","forge"]:
		var room: Node2D = factory.create_room(kind, 17)
		check(room.get_meta("room_kind") == kind, "room kind survives")
		check(room.get_meta("spawn") == Vector2(0,150) and room.get_meta("exit") == Vector2(0,270), "entrance contract")
		check(room.get_meta("bounds") == Rect2(-500,-240,1000,520), "bounds contract")
		check(room.get_node("Ground").z_index == -10 and room.get_node("Actors").y_sort_enabled, "layer contract")
		check(room.get_node("Ground/Floor").polygon.size() == 4, "diamond floor")
		check(room.get_node("Ground/Floor").texture != null, "real floor texture")
		check(room.get_node("Walls").get_child_count() >= 4, "cutaway walls")
		var actors: Node = room.get_node("Actors")
		check(actors.get_child_count() >= 8, "furnished preset")
		var signature := ""
		var collider_count := 0
		for prop in actors.get_children():
			signature += str(prop.get_meta("prop_kind", "")) + str(prop.position)
			if prop.has_node("Body/Shape"): collider_count += 1
			if prop.has_node("Art"): check(prop.get_node("Art").texture != null, "real prop texture")
		check(collider_count >= 4, "furniture colliders")
		check(not signature in signatures, "six distinct furniture layouts")
		signatures.append(signature)
		check(room.get_node("RoomLight").shadow_enabled, "room light shadows")
		check(room.get_node("RoomLight").has_meta("base_energy"), "light flicker preserves authored energy")
		check(room.get_node("Ground/Floor").uv[0].y == 2048.0, "floor texel scale remains human sized")
		if kind in ["inn","cottage"]: check(room.get_meta("floor_material", "") == "wood", "domestic wood floor")
		var pillars := 0
		for prop in actors.get_children():
			if prop.name.begins_with("Pillar"): pillars += 1
		check(pillars == 2, "banner has no central pillar occlusion")
		room.free()
	print("Interior checks: ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)
