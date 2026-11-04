extends RefCounted
static var cache: Dictionary = {}
static func texture(identifier: String) -> Texture2D:
	var names={"food.water":"water","core.herb":"herb"}
	if not names.has(identifier): return null
	if not cache.has(identifier):
		cache[identifier]=load("res://assets/packs/village-refresh/"+names[identifier]+".png")
	return cache[identifier]
