extends SceneTree

func _initialize() -> void:
	if not ResourceLoader.exists("res://scripts/life/SaveStore.gd"):
		push_error("SaveStore missing")
		quit(1)
		return
	var storage = load("res://scripts/life/SaveStore.gd")
	var path := "user://life-save.json"
	var first := {"version":1,"coins":16,"villagers":[],"v07":{"home_items":[]}}
	assert(storage.write(path,first) == OK)
	assert(storage.read(path).coins == 16)
	assert(storage.read(path).v07.home_items.is_empty())
	var second: Dictionary = first.duplicate(true)
	second.coins = 12
	assert(storage.write(path,second) == OK)
	assert(storage.read(path).coins == 12)
	assert(storage.read(path+".bak").coins == 16)
	if not ResourceLoader.exists("res://scripts/life/LifeState.gd"):
		push_error("LifeState missing")
		quit(1)
		return
	var state = load("res://scripts/life/LifeState.gd").new()
	assert(state.restore({}).is_empty())
	assert(state.snapshot().schema_version == 1)
	assert(not state.restore({"schema_version":99}).is_empty())
	assert(state.snapshot().schema_version == 1)
	var partial := FileAccess.open(path+".tmp",FileAccess.WRITE)
	partial.store_string("{broken")
	partial.close()
	assert(storage.read(path).coins == 12)
	assert(storage.write(path,{"version":1,"coins":NAN}) != OK)
	assert(storage.read(path).coins == 12)
	var broken := FileAccess.open(path,FileAccess.WRITE)
	broken.store_string("{broken")
	broken.close()
	assert(storage.read(path).coins == 16)
	assert(storage.write(path,second) == OK)
	assert(storage.read(path+".bak").coins == 16)
	print("LifeStateTest PASS")
	quit(0)
