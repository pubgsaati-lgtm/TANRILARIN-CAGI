extends SceneTree
# Run with isolated GODOT user profile: --headless --path . --script res://tests/MigrantConstructionSaveGodotTest.gd
# No game save, maplayout, asset or Git branch is written.
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var life = game.life
	var state = load("res://scripts/life/LifeState.gd").new()
	var snapshot: Dictionary = life.state.snapshot()
	var example: Dictionary = snapshot.properties.get("karakuyu.spare",{}).duplicate(true)
	if example.is_empty():
		push_error("No template home available; fixture cannot be constructed")
		game.free()
		quit(1)
		return
	example.built = false
	example.owners = []
	example.residents = []
	example.extra = true
	example.auto_house_for_visitor = "visitor_test"
	example.build_stage = 1
	example.construction = {"stage":1,"wood":0,"stone":0,"escrow":6,"next":life.state.now()+360,"owner":-2,"visitor_id":"visitor_test","status":"Malzeme bekliyor"}
	snapshot.properties["karakuyu.immigrant_house_visitor_test"] = example
	var passed: bool = state.restore(snapshot).is_empty()
	var invalid: Dictionary = snapshot.duplicate(true)
	invalid.properties["karakuyu.immigrant_house_visitor_test"].construction.erase("visitor_id")
	passed = passed and not state.restore(invalid).is_empty()
	invalid = snapshot.duplicate(true)
	invalid.properties["karakuyu.immigrant_house_visitor_test"].construction.visitor_id = "unrelated"
	passed = passed and not state.restore(invalid).is_empty()
	# Once occupied the immutable builder record, not the temporary visitor flag,
	# proves historical ownership of this completed construction.
	var complete: Dictionary = snapshot.duplicate(true)
	var house: Dictionary = complete.properties["karakuyu.immigrant_house_visitor_test"]
	house.erase("auto_house_for_visitor")
	house.builder_visitor = "visitor_test"
	house.built = true
	house.construction.stage = 4
	house.construction.escrow = 0
	passed = passed and state.restore(complete).is_empty()
	game.free()
	if passed:
		print("MigrantConstructionSaveGodotTest PASS")
	else:
		push_error("Immigrant building stage cannot roundtrip safely")
	quit(0 if passed else 1)
