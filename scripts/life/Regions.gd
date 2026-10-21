extends "res://scripts/life/LifeService.gd"

var templates: Array = []

func capture_current() -> Dictionary:
	var records: Array = []
	for person in game.villagers:
		var record: Dictionary = person.data.duplicate(true)
		record.x = person.position.x
		record.y = person.position.y
		records.append(record)
	var saved := {"people":records,"society":game.society.snapshot(),"conflict":game.conflict.snapshot(),"shrine":game.shrine_built,"meeting":game.meeting_built,"home_owned":game.home_owned,"home_items":game.home_items.duplicate(true),"home_layout_started":game.home_layout_started,"fire_lit":game.fire_lit}
	state.data.regions[state.data.region_id] = saved
	return saved

func people(region: String) -> Array:
	if region == state.data.region_id:
		var records: Array = []
		for person in game.villagers: records.append(person.data)
		return records
	return state.data.regions.get(region,{}).get("people",[])

func profile(region: String, identifier: int) -> Dictionary:
	for record in people(region):
		if int(record.id) == identifier: return record
	return {}

func travel(region: String) -> Dictionary:
	if catalog.entries.get(region,{}).get("kind") != "region" or region == state.data.region_id: return result(false,"Hedef köy geçersiz.")
	if game.inside_home or busy() or game._dialog_active() or game.player.position.distance_to(Vector2(1250,1500)) > 85: return result(false,"Köyün güney çıkışına git; önce mevcut işini bitir.")
	life.close()
	life.calls.cancel()
	game._advance_time(120)
	if game.game_over: return result(false,"Yolculukta yaşamını yitirdin.")
	capture_current()
	load_region(region)
	game._event(catalog.entries[region].name+" köyüne ulaştın. Yolculuk: 120 dakika.")
	return result(true,"Köye ulaştın.")

func load_region(region: String) -> void:
	if life.visits != null: life.visits.close()
	if templates.is_empty(): templates = game.initial_profiles.duplicate(true)
	life.calls.cancel()
	game.visitor = null
	game.selected = null
	game.follower_choice = null
	game.audience.clear()
	game.pending_audience.clear()
	game.stand_model = null
	game.ritual_marker = null
	game.home_model = null
	game.home_caption = null
	game.player.reparent(game)
	game.v07_fx.reparent(game)
	var previous = game.world
	game.remove_child(previous)
	previous.queue_free()
	state.data.region_id = region
	game.world = load("res://scripts/World.gd").new()
	game.world.configure_region(catalog.entries[region])
	if not state.data.regions.get(region,{}).get("people",[]).is_empty():
		game.world.saved_home_positions = {}
		for index in range(game.world.home_positions.size()):
			var property: Dictionary = state.data.properties.get(region+".home_"+str(index),{})
			if not property.is_empty(): game.world.saved_home_positions[str(index)] = point(property)-Vector2(0,30)
	game.add_child(game.world)
	game.player.reparent(game.world.depth_root)
	game.v07_fx.reparent(game.world)
	game.player.position = Vector2(1250,1460)
	game.villagers.clear()
	var saved: Dictionary = state.data.regions.get(region,{})
	var records: Array = saved.get("people",[])
	if records.is_empty():
		var desired_population: int = 30 if region=="karakuyu" else int(catalog.entries[region].population)
		for index in range(mini(desired_population,templates.size())):
			var record: Dictionary = templates[index].duplicate(true)
			record.uid = region+":"+str(index)
			if region != "karakuyu": record.name = ["Selim","Elif","Tahir","Dilan","Cem","İpek"][index%6]
			record.erase("life_statuses")
			var door: Vector2 = game.world.home_door(index)
			record.home_x = door.x
			record.home_y = door.y
			record.x = door.x
			record.y = door.y
			record.inside = false
			record.id = index
			life.blueprint.apply_profile(region,record)
			door = game.world.home_door(index)
			record.home_x = door.x
			record.home_y = door.y
			record.x = door.x
			record.y = door.y
			var work: Vector2 = game.world.work_site(str(record.job))
			record.work_x = work.x
			record.work_y = work.y
			records.append(record)
	# Old saves may contain only the original 10 Karakuyu residents.
	# Append only missing stress-test IDs; never overwrite saved NPCs.
	if region=="karakuyu":
		var known: Dictionary = {}
		for record in records:
			if record is Dictionary: known[str(int(record.get("id",-1)))]=true
		for index in range(10,mini(30,templates.size())):
			if known.has(str(index)): continue
			var newcomer: Dictionary = templates[index].duplicate(true)
			var original_home: int = posmod(index,10)
			var door: Vector2 = game.world.home_door(original_home)
			newcomer.uid = region+":"+str(index)
			newcomer.residence = region+".home_"+str(original_home)
			newcomer.household_id = region+".family_"+str(int(original_home/2))
			newcomer.home_id = original_home
			newcomer.home_x = door.x
			newcomer.home_y = door.y
			newcomer.x = door.x+(-48.0 if index%2==0 else 48.0)
			newcomer.y = door.y+48.0+44.0*float(int((index-10)/10))
			newcomer.inside = false
			records.append(newcomer)
	game.initial_profiles.clear()
	for record in records:
		record.id = int(record.id)
		var person = load("res://scripts/Villager.gd").new()
		person.setup(record,int(record.id))
		person.set_path_solver(Callable(game.world,"find_route"))
		person.worked.connect(game._on_villager_worked)
		game.world.depth_root.add_child(person)
		game.villagers.append(person)
		game.initial_profiles.append(record.duplicate(true))
		if int(record.id) < game.world.home_positions.size(): game.world.label_home(int(record.id),str(record.name))
		person.sync_after_load()
	game.society.restore(saved.get("society",{}))
	for person in game.villagers: game.society.ensure(person.data)
	game.conflict.restore(saved.get("conflict",{}))
	game.shrine_built = saved.get("shrine",false)
	game.meeting_built = saved.get("meeting",false)
	if game.shrine_built: game.world.show_altar()
	if game.meeting_built: game.world.show_meeting_circle()
	game.home_owned = saved.get("home_owned",false)
	game.home_items = saved.get("home_items",[]).duplicate(true)
	game.home_layout_started = saved.get("home_layout_started",false)
	game.fire_lit = saved.get("fire_lit",false)
	if game.home_owned: game._v07_install_home()
	life.home_id = region+".founder_home"
	life.requests.initialize_people()
	life.community.initialize()
	life.properties.initialize_region()
	preload("res://scripts/life/WorldEditor.gd").sync_authored_home_positions(life)
	life.visits.configure_region()
	life.refresh_markers()
	game._v07_show_stand()
	game._update_routines()
	life.leadership.sync_actor()
	game._update_all_ui()

func summary() -> Array[Dictionary]:
	var summaries: Array[Dictionary] = []
	for identifier in catalog.entries:
		if catalog.entries[identifier].kind != "region": continue
		var followers := 0
		for record in people(identifier):
			if record.get("follower",false) and not record.get("dead",false): followers += 1
		summaries.append({"id":identifier,"name":catalog.entries[identifier].name,"followers":followers})
	return summaries
