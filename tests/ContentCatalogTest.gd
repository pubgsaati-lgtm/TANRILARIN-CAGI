extends SceneTree

func _initialize() -> void:
	if not ResourceLoader.exists("res://scripts/content/ContentCatalog.gd"):
		push_error("Content catalog missing")
		quit(1)
		return
	var catalog = load("res://scripts/content/ContentCatalog.gd").new()
	assert(catalog.load_directory("res://content"))
	assert(catalog.query("prophecy","yağmur",0,25).size() == 1)
	assert(catalog.load_directory("res://content/examples"))
	assert(catalog.get_entry("demo.rite").category == "ritual")
	var entries: Array = []
	for index in range(1000):
		var entry: Dictionary = {"id":"stress.item_%d" % index,"category":"material","name":"Malzeme %d" % index,"description":"Test"}
		match index%5:
			1: entry.merge({"category":"prophecy","event":"wealth","target":20},true)
			2: entry.merge({"category":"spell","costs":[{"resource":"mana","amount":1}],"effects":[{"type":"vision","text":"Test"}]},true)
			3: entry.merge({"category":"offering","costs":[{"resource":"coins","amount":1}],"effects":[{"type":"resource","resource":"stress.item_0","amount":1}]},true)
			4: entry.merge({"category":"ritual","steps":[{"type":"gather"},{"type":"wait","minutes":1}]},true)
		entries.append(entry)
	var start: int = Time.get_ticks_msec()
	assert(catalog.load_pack({"schema_version":1,"pack_id":"stress","entries":entries},"stress"))
	var page: Array = catalog.query("material","Malzeme",25,25)
	assert(page.size() == 25)
	assert(page[0]["id"] != catalog.query("material","Malzeme",0,25)[0]["id"])
	print("CATALOG 1000 entries + query: %d ms" % (Time.get_ticks_msec()-start))
	assert(not catalog.load_pack({"schema_version":1,"pack_id":"stress","entries":[entries[0]]},"duplicate"))
	assert(not catalog.load_pack({"schema_version":1,"pack_id":"bad","entries":[{"id":"bad.x","category":"spell","name":"Bad","description":"Bad","costs":[{"resource":"missing.x","amount":1}],"effects":[]}]},"missing ref"))
	assert(catalog.get_entry("bad.x").is_empty())
	assert(not catalog.load_pack({"schema_version":1,"pack_id":"bad","entries":[{"id":"bad.x","category":"unknown","name":"Bad","description":"Bad"}]},"category"))
	assert(not catalog.load_pack({"schema_version":1,"pack_id":"bad","entries":[{"id":"bad.x","category":"ritual","name":"Bad","description":"Bad","steps":[{"type":"execute_code"}]}]},"operation"))
	assert(not catalog.load_pack({"schema_version":1,"pack_id":"bad","entries":[{"id":"bad.x","category":"material","name":"Bad","description":"Bad","costs":[{"resource":"coins","amount":-1}]}]},"negative"))
	assert(not catalog.load_pack({"schema_version":1,"pack_id":"bad","entries":[{"id":"bad.x","category":"prophecy","name":"Bad","description":"Bad","event":"rain","target":4}]},"unsupported event count"))
	var broken = FileAccess.open("user://broken.json",FileAccess.WRITE)
	broken.store_string("{invalid")
	broken.close()
	assert(not catalog.load_directory("user://"))
	assert(catalog.errors.any(func(message): return message.contains("broken.json")))
	print("ContentCatalogTest PASS")
	quit(0)
