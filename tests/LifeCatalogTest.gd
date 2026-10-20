extends SceneTree

func _initialize() -> void:
	if not ResourceLoader.exists("res://scripts/life/LifeCatalog.gd"):
		push_error("LifeCatalog missing")
		quit(1)
		return
	var catalog = load("res://scripts/life/LifeCatalog.gd").new()
	assert(catalog.load_directory("res://content/life"))
	assert(catalog.entries.has("food.raw_meat"))
	assert(not catalog.validate([{"id":"a","kind":"item","name":"A"},{"id":"a","kind":"item","name":"A"}]).is_empty())
	assert(not catalog.validate([{"id":"x","kind":"effect","name":"X","operation":"execute"}]).is_empty())
	assert(not catalog.validate([{"id":"x","kind":"item","name":"X","value":NAN}]).is_empty())
	assert(not catalog.validate([{"id":"x","kind":"recipe","name":"X","inputs":{"missing":1},"output":"missing","minutes":30}]).is_empty())
	var definitions: Array = []
	for index in range(1000):
		definitions.append({"id":"test.item_%d" % index,"kind":"item","name":"Item %d" % index})
	assert(catalog.validate(definitions).is_empty())
	for definition in definitions: catalog.entries[definition.id] = definition
	assert(catalog.query("item","Item",25,25).size() == 25)
	assert(catalog.query("item","Item",0,25)[0].id != catalog.query("item","Item",25,25)[0].id)
	assert(not catalog.validate([{"id":"bad.shop","kind":"shop","name":"Bad","region":"karakuyu","x":100,"y":100,"goods":{"food.water":{"buy":1,"sell":2,"stock":4}}}]).is_empty())
	print("LifeCatalogTest PASS")
	quit(0)
