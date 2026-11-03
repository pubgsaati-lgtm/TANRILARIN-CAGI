extends "res://scripts/life/LifeService.gd"

var templates: Array = []

# Only temporary 30-NPC stress profiles qualify. Real settlers have family_new
# or separate residences and must never be silently removed.
static func is_stress_only(record: Dictionary, region: String) -> bool:
	if region!="karakuyu": return false
	var identifier: int = int(record.get("id",-1))
	if identifier<10 or identifier>=30: return false
	var home: int = posmod(identifier,10)
	var uid: String = str(record.get("uid",""))
	return (uid.is_empty() or uid=="karakuyu:"+str(identifier)) and str(record.get("residence",""))=="karakuyu.home_"+str(home) and str(record.get("household_id",""))=="karakuyu.family_"+str(int(home/2)) and int(record.get("home_id",-1))==home

# Reusable after both save restoration stages: the original user save is
# never overwritten here; temporary NPCs move into a reversible archive.
func archive_stress_region(region: String) -> void:
	if region!="karakuyu": return
	var saved: Dictionary = state.data.regions.get(region,{})
	if saved.is_empty(): return
	var archive: Array = saved.get("stress_test_archive",[])
	var records: Array = saved.get("people",[])
	# Save schema requires sequential IDs. If this village already contains
	# REAL immigrant residents among IDs 10+, do not partially filter/reindex.
	# Their titles and references are more important than a stress cleanup.
	for person in records:
		if person is Dictionary and int(person.get("id",-1))>=10 and not is_stress_only(person,region):
			return
	var retained: Array = []
	for record in records:
		if record is Dictionary and is_stress_only(record,region):
			var found: bool = false
			for previous in archive:
				if previous is Dictionary and int(previous.get("id",-1))==int(record.id):
					found = true
					break
			if not found: archive.append(record.duplicate(true))
		else:
			retained.append(record)
	# Remove only the archived test occupants from live household/room lists.
	# A reversible snapshot keeps the former memberships; property ownership,
	# furniture, construction, title history and official deeds do not change.
	var stress_ids: Dictionary = {}
	for person in archive:
		if person is Dictionary: stress_ids[str(int(person.get("id",-1)))] = true
	var former_residents: Dictionary = saved.get("stress_property_links",{})
	for property_id in state.data.properties:
		var property: Dictionary = state.data.properties[property_id]
		if str(property.get("region",""))!=region: continue
		var residents: Array = property.get("residents",[])
		var updated: Array = []
		for identifier in residents:
			if stress_ids.has(str(int(identifier))) and not property.get("owners",[]).has(int(identifier)):
				continue
			updated.append(identifier)
		if updated.size()!=residents.size():
			if not former_residents.has(property_id): former_residents[property_id] = residents.duplicate(true)
			property.residents = updated
	var former_households: Dictionary = saved.get("stress_household_links",{})
	for household_id in state.data.households:
		var household: Dictionary = state.data.households[household_id]
		if str(household.get("region",""))!=region: continue
		var members: Array = household.get("members",[])
		var updated: Array = []
		for identifier in members:
			if not stress_ids.has(str(int(identifier))): updated.append(identifier)
		if updated.size()!=members.size():
			if not former_households.has(household_id): former_households[household_id] = members.duplicate(true)
			household.members = updated
	saved.stress_property_links = former_residents
	saved.stress_household_links = former_households
	saved.people = retained
	saved.stress_test_archive = archive
	state.data.regions[region] = saved

func capture_current() -> Dictionary:
	var records: Array = []
	for person in game.villagers:
		var record: Dictionary = person.data.duplicate(true)
		record.x = person.position.x
		record.y = person.position.y
		records.append(record)
	var old_region: Dictionary = state.data.regions.get(state.data.region_id,{})
	var saved := {"stress_test_archive":old_region.get("stress_test_archive",[]).duplicate(true),"stress_property_links":old_region.get("stress_property_links",{}).duplicate(true),"stress_household_links":old_region.get("stress_household_links",{}).duplicate(true),"people":records,"society":game.society.snapshot(),"conflict":game.conflict.snapshot(),"shrine":game.shrine_built,"meeting":game.meeting_built,"home_owned":game.home_owned,"home_items":game.home_items.duplicate(true),"home_layout_started":game.home_layout_started,"fire_lit":game.fire_lit}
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
	var duration: int = life.travel_conditions.minutes()
	game._advance_time(duration)
	if game.game_over: return result(false,"Yolculukta yaşamını yitirdin.")
	capture_current()
	load_region(region)
	game._event(catalog.entries[region].name+" köyüne ulaştın. Yolculuk: %d dakika." % duration)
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
		var desired_population: int = 10 if region=="karakuyu" else int(catalog.entries[region].population)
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
	archive_stress_region(region)
	records = state.data.regions.get(region,{}).get("people",records)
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
