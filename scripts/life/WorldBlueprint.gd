extends RefCounted

var config: Dictionary = {"schema_version":1,"regions":{}}
var error := ""

func load_config(path: String) -> bool:
	var parser := JSON.new()
	if not FileAccess.file_exists(path) or parser.parse(FileAccess.get_file_as_string(path))!=OK:
		error = "Dünya taslağı okunamadı."
		return false
	return install(parser.data)

func install(candidate: Variant) -> bool:
	error = "Dünya taslağı geçersiz; önceki tanım korundu."
	if not candidate is Dictionary or candidate.get("schema_version")!=1 or not candidate.get("regions") is Dictionary: return false
	if candidate.regions.size()!=2: return false
	for region in ["karakuyu","sile"]:
		var entry = candidate.regions.get(region)
		if not entry is Dictionary: return false
		if not entry.get("culture") is String or entry.culture.length()>150: return false
		if not preload("res://scripts/life/LivingSchema.gd").integer(entry.get("prayer_offset"),-30,30): return false
		for field in ["roof","ground"]:
			if not entry.get(field) is String or not Color.html_is_valid(entry[field]): return false
		for field in ["npcs","homes"]:
			if not entry.get(field) is Array or entry[field].size()>32: return false
			var seen: Array = []
			for record in entry[field]:
				if not record is Dictionary or not preload("res://scripts/life/LivingSchema.gd").integer(record.get("id"),0,31) or int(record.id) in seen: return false
				seen.append(int(record.id))
				if not preload("res://scripts/life/LivingSchema.gd").integer(record.get("x"),100,2300) or not preload("res://scripts/life/LivingSchema.gd").integer(record.get("y"),200,1460): return false
				if field=="npcs":
					for label in ["name","job"]:
						if not record.get(label) is String or record[label].is_empty() or record[label].length()>80: return false
				elif not preload("res://scripts/life/LivingSchema.gd").integer(record.get("style"),0,4): return false
	config = candidate.duplicate(true)
	error = ""
	return true

func region(identifier: String) -> Dictionary:
	return config.regions.get(identifier,{})

func apply_profile(identifier: String, profile: Dictionary) -> void:
	for record in region(identifier).get("npcs",[]):
		if int(record.id)!=int(profile.id): continue
		for field in ["name","job","x","y"]: profile[field] = record[field]
		profile.home_x = record.x
		profile.home_y = record.y
