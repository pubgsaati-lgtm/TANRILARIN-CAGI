extends RefCounted
static var cached: Dictionary={}
static func entries(region: String) -> Array:
	if cached.is_empty():
		var parsed=JSON.parse_string(FileAccess.get_file_as_string("res://content/living/world-decor.json"))
		if parsed is Dictionary: cached=parsed.get("regions",{})
	return cached.get(region,[])
static func position(entry: Dictionary, overrides: Dictionary) -> Vector2:
	var edit: Dictionary=overrides.get(str(entry.key),{})
	return Vector2(float(edit.get("x",entry.x)),float(edit.get("y",entry.y)))
static func install(world) -> void:
	for entry in entries(world.region_id):
		var kind: String=str(entry.get("type","legacy"))
		if kind not in ["tree","plant","table","shrub"] or world._visual_hidden(entry.key): continue
		var at=position(entry,world.authored_visual_overrides)
		if kind=="tree":
			world.add_object("res://assets/objects/tree_0.png",at,-1.0,"",entry.key)
			var tree=world.town_objects.back()
			tree.get_child(0).scale=Vector2.ONE*(float(entry.height)/tree.get_child(0).texture.get_height())
			if entry.get("harvest",false): world.harvest_trees.append(world.town_objects.back())
		else:
			var sprite=Sprite2D.new()
			sprite.texture=load(world._visual_asset(entry.key,entry.asset))
			sprite.position=at
			sprite.scale=Vector2.ONE*(float(entry.width)/sprite.texture.get_width())
			sprite.offset=Vector2(0,0 if kind in ["table","shrub"] else -sprite.texture.get_height()*0.5)
			sprite.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
			world.depth_root.add_child(sprite)
			world.town_objects.append(sprite)
