extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(value: bool, message: String) -> void:
	if not value: failures.append(message)
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var life = game.life
	var venue := ""
	for identifier in life.state.data.properties:
		var property: Dictionary = life.state.data.properties[identifier]
		if property.get("region")==life.state.data.region_id and property.get("public_access",false) and property.get("building_kind","") in ["mescit","tekke","dergah"]:
			venue = identifier
			break
	check(not venue.is_empty(),"new game ships an accessible public prayer venue")
	if not venue.is_empty():
		var property: Dictionary = life.state.data.properties[venue]
		check(venue=="karakuyu.native_legacy_6","existing legacy temple supplies the native prayer room")
		var hotspot_found := false
		for hotspot in game.world.get_meta("toolkit_doors",[]):
			if hotspot.id==venue:
				hotspot_found = hotspot.position.is_equal_approx(Vector2(1710,1216))
		check(hotspot_found,"shipped temple E door is installed without optional maplayout")
		var original: String = JSON.stringify(property)
		load("res://scripts/life/WorldEditor.gd").ensure_properties(life,{"schema_version":0})
		check(JSON.stringify(property)==original,"invalid optional map never rewrites existing native deed or layout")
		var editor = load("res://scripts/life/WorldEditor.gd")
		for native_id in ["legacy_6","legacy_2"]:
			var relocated: Dictionary = {"schema_version":1,"regions":{"karakuyu":[],"sile":[]},"native_positions":{"karakuyu":{native_id:[1900,1100]}}}
			check(not editor.valid(relocated),"quest-linked native relocation is rejected: "+native_id)
			editor.ensure_properties(life,relocated)
			check(JSON.stringify(property)==original,"rejected relocation preserves native deed and furniture")
			var doors: Array = editor.linked_doors("karakuyu",relocated)
			check(doors.any(func(door): return door.id==venue and door.position.is_equal_approx(Vector2(1710,1216))),"rejected relocation leaves public prayer door at actual building")
		var previous: Array = property.layout.duplicate(true)
		game.player.position = Vector2(property.x,property.y)
		check(life.enter(venue).ok,"visitor enters shipped public venue through real property access")
		var room = game.v07_home
		var mats: Array = room.furniture.filter(func(item): return life.personal_prayer.is_mat(item))
		check(not mats.is_empty(),"actual shipped room contains usable prayer mats without test injection")
		check(mats.size()<=4,"gentle migration adds at most four mats")
		for authored in previous:
			check(room.furniture.any(func(item): return item.get("studio_id","")==authored.get("studio_id","!") and item.get("x")==authored.get("x") and item.get("y")==authored.get("y")),"existing authored furniture stays in place")
		if not mats.is_empty():
			var spot := Vector2(mats[0].x,mats[0].y)
			check(not room.guest_route(room.ENTRY,spot).is_empty(),"actual default mat is reachable from entry")
			room.actor_position = spot
			check(life.personal_prayer.start().ok,"ordinary visitor can start prayer on shipped mat")
			life.personal_prayer.cancel()
			life.capture_home()
			check(load("res://scripts/life/LifeState.gd").new().restore(life.state.snapshot()).is_empty(),"default mats and initialization marker validate on save")
			room.furniture.assign(room.furniture.filter(func(item): return not life.personal_prayer.is_mat(item)))
			life.capture_home()
			game._v07_home_action("exit",{})
			game.player.position = Vector2(property.x,property.y)
			check(life.enter(venue).ok,"reenter after intentionally removing mats")
			check(not room.furniture.any(func(item): return life.personal_prayer.is_mat(item)),"deleted saved mats are not recreated")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("DefaultPrayerMatTest PASS")
	quit(0 if failures.is_empty() else 1)
