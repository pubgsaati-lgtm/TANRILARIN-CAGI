extends SceneTree
var failures: Array[String] = []
func _initialize(): call_deferred("run")
func check(value: bool, message: String):
	if not value: failures.append(message)
func run():
	var helper = load("res://scripts/life/ReadyBuildings.gd")
	if helper==null:
		push_error("Ready building runtime missing")
		quit(1)
		return
	var presets: Dictionary = helper.catalog()
	check(presets.size()==16,"seven legacy and nine multi-room furnished building packages")
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var life = game.life
	var room = game.v07_home
	var editor = load("res://scripts/life/WorldEditor.gd")
	var document: Dictionary = {"schema_version":1,"regions":{"karakuyu":[],"sile":[]}}
	var pairs: Dictionary = {}
	for key in presets:
		var preset: Dictionary = presets[key]
		check(FileAccess.file_exists(preset.asset),"exterior PNG exists: "+key)
		var property: Dictionary = {"layout":[],"furnished":false,"ready_preset":key}
		helper.furnish(property,key)
		check(not property.layout.is_empty(),"furnished: "+key)
		for item in property.layout:
			check(FileAccess.file_exists(item.asset),"interior PNG exists")
		check(property.layout.size()<=100,"bounded furniture")
		var before: String = JSON.stringify(property.layout)
		helper.furnish(property,"farm")
		check(JSON.stringify(property.layout)==before,"never overwrite saved furniture")
		pairs[str(preset.floor)+":"+str(preset.wall)]=true
		for item in property.layout:
			check(life.interiors.valid(item),"runtime furniture schema: "+key+"/"+str(item.id))
		var room_id: String = "karakuyu.test_ready_"+str(key)
		property.merge({"name":preset.name,"region":"karakuyu","x":1000.0,"y":800.0,"owners":[],"residents":[],"history":[],"damage":0,"price":25,"built":true,"fire_lit":false,"building_kind":preset.building_kind})
		life.state.data.properties[room_id] = property
		life.home_id = room_id
		room.configure(property.layout,false)
		if property.has("floorplan"):
			var floorplan = load("res://scripts/life/FloorplanRooms.gd")
			for door in floorplan.floor_data(room).doors:
				property.floor_doors["0"][str(door.id)] = true
			room.refresh_routes()
		check(room.walkable(room.ENTRY),"real runtime entry is walkable: "+key)
		check(room.route_warning.is_empty(),"real runtime furniture is reachable: "+key+" "+room.route_warning)
		var snapshot: Array = room.snapshot()
		# Existing runtime pantry migration may append storage; every authored
		# item must still remain exactly once, with its authored location intact.
		for authored in property.layout:
			var matches: Array = snapshot.filter(func(item): return item.get("studio_id","")==authored.studio_id)
			check(matches.size()==1,"configure preserves unique authored object: "+key+"/"+str(authored.id))
			if matches.size()==1: check(Vector2(matches[0].x,matches[0].y).is_equal_approx(Vector2(authored.x,authored.y)),"configure preserves authored position: "+key+"/"+str(authored.id))
		var validation: Array = load("res://scripts/life/LifeState.gd").new().restore(life.state.snapshot())
		check(validation.is_empty(),"furnished preset saves: "+key+" "+str(validation))
		for suffix in ["a","b"]:
			var building_id: String = "ready_"+str(key)+"_"+suffix
			var building: Dictionary = {"id":building_id,"kind":"building","service":preset.service,"ready_preset":key,"name":preset.name,"price":25,"asset":preset.asset,"x":1000.0,"y":800.0,"width":170.0,"height":165.0,"angle":0.0,"solid":true}
			if preset.service=="shop":
				building.shop_kind = preset.shop_kind
				building.owner_id = 0
			document.regions.karakuyu.append(building)
			document.regions.karakuyu.append({"id":"door_"+building_id,"kind":"door","building_id":building_id,"x":1000.0,"y":850.0,"width":40.0,"height":40.0,"angle":0.0,"solid":false})
	check(pairs.size()>=5,"different actual floor and wall combinations")
	check(helper.style("karakuyu.home_0")==helper.style("karakuyu.home_0"),"stable style")
	check(helper.style("karakuyu.home_0")!=helper.style("karakuyu.home_1"),"neighbor styles differ")
	var saved: Dictionary = {"layout":[{"type":6,"books":[42]}],"furnished":true}
	helper.furnish(saved,"village")
	check(saved.layout[0].books==[42],"saved shelf content preserved")
	check(editor.valid(document),"all authored presets validate")
	var invalid: Dictionary = document.duplicate(true)
	invalid.regions.karakuyu[0].ready_preset = "unknown_preset"
	check(not editor.valid(invalid),"unknown runtime ready_preset is rejected")
	invalid = document.duplicate(true)
	invalid.regions.karakuyu[0].ready_preset = "tailor"
	check(not editor.valid(invalid),"house cannot claim a shop preset")
	editor.ensure_properties(life,document)
	var linked: Array[Dictionary] = editor.linked_doors("karakuyu",document)
	var door_ids: Dictionary = {}
	for door in linked:
		check(not door_ids.has(door.id),"two placed copies have unique door identity")
		door_ids[door.id] = true
	for key in ["village","farm","merchant","dergah"]:
		var first_id: String = "karakuyu.toolkit_ready_"+str(key)+"_a"
		var second_id: String = "karakuyu.toolkit_ready_"+str(key)+"_b"
		check(life.state.data.properties.has(first_id) and life.state.data.properties.has(second_id),"two preset rooms are created: "+key)
		var first: Dictionary = life.state.data.properties.get(first_id,{})
		var second: Dictionary = life.state.data.properties.get(second_id,{})
		check(first.get("furnished",false) and second.get("furnished",false),"new property is immediately furnished: "+key)
		check(door_ids.has(first_id) and door_ids.has(second_id),"each copy links to its own property: "+key)
		if not first.get("layout",[]).is_empty():
			first.layout[0].x = 333.0
			editor.ensure_properties(life,document)
			check(first.layout[0].x==333.0,"map refresh preserves saved room edits: "+key)
			check(second.layout[0].x!=333.0,"copies do not alias furniture: "+key)
	var saved_errors: Array = load("res://scripts/life/LifeState.gd").new().restore(life.state.snapshot())
	check(saved_errors.is_empty(),"all newly authored properties survive save validation: "+str(saved_errors))
	var imported = load("res://scripts/visual/ImportedMaterials.gd")
	imported.reload()
	check(imported.settings_for("karakuyu.home_0","floor").wetness==0,"ordinary interiors dry")
	check(imported.settings_for("demo.material_room","floor").material=="WoodFloor064","custom material wins")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("ReadyBuildingsTest PASS")
	quit(0 if failures.is_empty() else 1)
