extends RefCounted
## Data-only presets; never replace a saved layout or change ownership.
static var cached: Dictionary = {}
static var room_styles: Dictionary = {}
const ORDER = ["village","farm","merchant","tailor","carpenter","herbalist","dergah"]
static func catalog() -> Dictionary:
	if cached.is_empty():
		var doc = JSON.parse_string(FileAccess.get_file_as_string("res://content/living/ready_buildings.json"))
		if doc is Dictionary and doc.get("schema_version")==1: cached = doc.get("presets",{})
	return cached
static func style(room_id: String) -> String:
	if room_styles.has(room_id): return room_styles[room_id]
	var ending := room_id.get_slice("home_",1)
	if not ending.is_empty() and ending.is_valid_int(): return ORDER[posmod(int(ending),6)]
	return ORDER[posmod(room_id.hash(),6)]
static func select_room(room_id: String, property: Dictionary) -> void:
	var selected: String = str(property.get("ready_preset",""))
	if catalog().has(selected): room_styles[room_id] = selected
	elif property.get("building_kind","") in ["dergah","tekke"]: room_styles[room_id] = "dergah"
	else: room_styles.erase(room_id)
static func surface(room_id: String, slot: String) -> Dictionary:
	if room_id.is_empty(): return {}
	var entry: Dictionary = catalog().get(style(room_id),{})
	if entry.is_empty() or slot not in ["floor","wall"]: return {}
	var material: String = str(entry[slot])
	# Interior finishes must not reuse outdoor cobblestones or damaged plaster.
	if material in ["stone","stonewall"]: material = "limestone"
	elif material=="plaster": material = "wall"
	return {"material":"ready_"+material,"tile":190 if slot=="floor" else 240,"angle":90 if entry[slot]=="planks" else 0,"wetness":0,"parallax":0}
static func furnish(property: Dictionary, preset_id: String) -> void:
	if property.get("furnished",false) or not property.get("layout",[]).is_empty(): return
	var preset: Dictionary = catalog().get(preset_id,{})
	if preset.is_empty(): return
	var result: Array[Dictionary] = []
	for definition in ([] if preset_id.begins_with("anatolian_") or preset_id in ["village","farm"] else preset.items):
		var item: Dictionary = definition.duplicate(true)
		item.studio_id = "ready_"+str(item.id)
		item.type = {"decor":7,"bookshelf":6,"seat":1,"fireplace":4,"door":3,"altar":3,"bed":0}[item.behavior]
		item.rotation = 0
		result.append(item)
	property.layout = result
	property.furnished = true
	property.ready_preset = preset_id
	if preset.has("floorplan"):
		preload("res://scripts/life/FloorplanRooms.gd").install(property,str(preset.floorplan))
