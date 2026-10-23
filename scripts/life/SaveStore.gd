extends RefCounted

static func valid_game(data: Dictionary) -> bool:
	if not valid(data) or data.get("version") != 1: return false
	if data.has("first_chapter") and not preload("res://scripts/life/FirstChapterSchema.gd").valid(data.first_chapter): return false
	if data.has("player_display_name") and (not data["player_display_name"] is String or data["player_display_name"].length()>24): return false
	for key_flag in ["inherited_key_pending","inherited_key_on_ring"]:
		if data.has(key_flag) and not data[key_flag] is bool: return false
	for field in ["day","minute","speed","sermon_count","wood","stone","coins","player_x","player_y","influence","suspicion","story_step"]:
		if data.has(field) and (not (data[field] is int or data[field] is float) or float(data[field]) < 0): return false
	for field in ["v07","v08","omens","conflict_v08","climate_v06","life","active_world_event"]:
		if data.has(field) and not data[field] is Dictionary: return false
	for field in ["villagers","journal","archived_v03_residents","met_residents","helped_residents","sermon_history"]:
		if data.has(field) and not data[field] is Array: return false
	for person in data.get("villagers",[]):
		if not person is Dictionary or not (person.get("id") is int or person.get("id") is float): return false
		if not preload("res://scripts/life/LivingSchema.gd").valid_stock(person): return false
		for field in ["x","y","hp","money","trust","interest","doubt"]:
			if person.has(field) and not (person[field] is int or person[field] is float): return false
	var home: Dictionary = data.get("v07",{})
	if home.has("founder_birth_day"):
		var birth=home.founder_birth_day
		if not (birth is int or birth is float) or float(birth)!=floorf(float(birth)): return false
	if home.has("home_items") and not home.home_items is Array: return false
	for item in home.get("home_items",[]):
		if not item is Dictionary: return false
		for field in ["type","x","y"]:
			if not (item.get(field) is int or item.get(field) is float): return false
	return true

static func valid(value: Variant, depth: int = 0) -> bool:
	if depth > 64: return false
	if value is float: return is_finite(value)
	if value is Dictionary:
		for key in value:
			if not (key is String or key is StringName) or not valid(value[key],depth+1): return false
		return true
	if value is Array:
		for item in value:
			if not valid(item,depth+1): return false
		return true
	return value == null or value is String or value is StringName or value is int or value is bool

static func read_exact(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var file := FileAccess.open(path,FileAccess.READ)
	if file == null: return {}
	var parser := JSON.new()
	var error := parser.parse(file.get_as_text())
	file.close()
	if error != OK or not parser.data is Dictionary: return {}
	var data: Dictionary = parser.data
	if data.get("version") != 1 or not valid(data): return {}
	return data

static func read(path: String) -> Dictionary:
	var data := read_exact(path)
	return read_exact(path+".bak") if data.is_empty() else data

static func write(path: String, data: Dictionary) -> Error:
	if data.get("version") != 1 or not valid(data): return ERR_INVALID_DATA
	var temporary := path+".tmp"
	var file := FileAccess.open(temporary,FileAccess.WRITE)
	if file == null: return FileAccess.get_open_error()
	file.store_string(JSON.stringify(data,"  "))
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK: return error
	if read_exact(temporary).is_empty(): return ERR_FILE_CORRUPT
	var absolute := ProjectSettings.globalize_path(path)
	if not read_exact(path).is_empty():
		error = DirAccess.copy_absolute(absolute,absolute+".bak.tmp")
		if error != OK: return error
		if read_exact(path+".bak.tmp").is_empty(): return ERR_FILE_CORRUPT
		error = DirAccess.rename_absolute(absolute+".bak.tmp",absolute+".bak")
		if error != OK: return error
	return DirAccess.rename_absolute(absolute+".tmp",absolute)
