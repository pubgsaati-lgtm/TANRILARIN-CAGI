extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	await physics_frame
	game.set_process(false)
	var life = game.life
	var identifier := "karakuyu.toolkit_lodge_entry_test"
	var editor = load("res://scripts/life/WorldEditor.gd")
	var entry := {"id":"lodge_entry_test","kind":"building","service":"house","ready_preset":"dergah","name":"Dergâh","asset":"res://assets/packs/dergah-kit/exterior.png","x":528,"y":432,"width":174,"height":165,"angle":0,"solid":true}
	var linked_door := {"id":"lodge_entry_door","kind":"door","building_id":"lodge_entry_test","x":528,"y":462,"width":40,"height":40,"angle":0,"solid":false}
	var document := {"schema_version":1,"regions":{"karakuyu":[entry,linked_door],"sile":[]}}
	editor.ensure_properties(life,document)
	editor.apply_world(game.world,document)
	var divan := {"id":"test_divan","asset":"res://assets/packs/dergah-kit/divan.png","x":950,"y":400,"width":160,"height":100,"angle":0,"z":0,"flip_x":false,"flip_y":false,"solid":false,"collision":{"width":80,"height":40},"behavior":"decor"}
	life.interiors.rooms[identifier]=[life.interiors.furniture_defaults(divan)]
	var property: Dictionary = life.state.data.properties.get(identifier,{})
	var ok: bool = not property.is_empty() and property.get("owners",[])==[-1]
	var door := Vector2.ZERO
	for hotspot in game.world.get_meta("toolkit_doors",[]):
		if str(hotspot.id)==identifier: door=hotspot.position
	game.player.position = door+Vector2(0,25)
	await physics_frame
	ok = ok and door!=Vector2.ZERO and life.properties.can_enter(identifier)
	var target: Dictionary = life.INTERACTIONS.target(life)
	print("LODGE_TARGET: ",target)
	ok = ok and target.get("id","")==identifier
	ok = ok and life.enter(identifier).ok and game.inside_home
	ok = ok and life.gatherings.venue_valid(identifier)
	var found_divan := false
	var seat_available := false
	for item in game.v07_home.furniture:
		if str(item.get("asset","")).ends_with("/dergah-kit/divan.png"):
			found_divan = item.get("behavior","")=="seat" and item.get("seatable",false)
			seat_available = game.v07_home.seats.available().has(str(item.get("seat_id","")))
			seat_available = seat_available and game.v07_home.seats.claim_player(game.v07_home.furniture.find(item))
	ok = ok and found_divan and seat_available
	if not ok: push_error("Lodge entry, meeting access or divan failed")
	else: print("LodgeEntryIntegrationTest PASS")
	game.free()
	quit(0 if ok else 1)
