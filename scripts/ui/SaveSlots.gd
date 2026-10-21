extends RefCounted
## Fresh characters never overwrite historical saves. Only whitelisted user:// paths.
const STORE := preload("res://scripts/life/SaveStore.gd")
const CLASSIC := "user://tanrilarin_cagi_godot_v04.json"
const LEGACY := "user://tanrilarin_cagi_godot_v01.json"
const PREFIX := "tanrilarin_cagi_slot_"
const SUFFIX := ".json"

static func safe_path(path: String) -> bool:
	if path in [CLASSIC,LEGACY]:
		return true
	if not path.begins_with("user://"+PREFIX) or not path.ends_with(SUFFIX):
		return false
	var identifier := path.trim_prefix("user://"+PREFIX).trim_suffix(SUFFIX)
	for character in identifier:
		if character not in "0123456789_":
			return false
	return not identifier.is_empty() and identifier.length()<=45

static func present(path: String) -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path+".bak")

static func new_path() -> String:
	var unique := str(int(Time.get_unix_time_from_system()))+"_"+str(Time.get_ticks_msec())
	for attempt in range(10000):
		var path := "user://"+PREFIX+unique+"_"+str(attempt)+SUFFIX
		if not present(path):
			return path
	return ""

static func list_entries() -> Array[Dictionary]:
	var paths: Array[String] = []
	var directory := DirAccess.open("user://")
	if directory != null:
		for filename in directory.get_files():
			var path := "user://"+filename
			if path.begins_with("user://"+PREFIX) and path.ends_with(SUFFIX) and safe_path(path):
				paths.append(path)
	paths.sort()
	paths.reverse()
	if present(CLASSIC):
		paths.push_front(CLASSIC)
	if present(LEGACY):
		paths.append(LEGACY)
	var result: Array[Dictionary] = []
	for path in paths:
		var saved: Dictionary = STORE.read(path)
		if saved.is_empty() or not STORE.valid_game(saved):
			continue
		var label := "%s · %d. gün" % [str(saved.get("player_display_name","Kurucu")),int(saved.get("day",1))]
		if path == CLASSIC: label += " · Eski ana kayıt"
		if path == LEGACY: label += " · Eski V0.1"
		result.append({"path":path,"label":label})
		if result.size()>=100: break
	return result
