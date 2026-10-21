extends RefCounted
## Visual preferences are separate from user://tanrilarin_cagi_godot_v04.json.
## Never read, overwrite or migrate gameplay saves.
const FILE_PATH := "user://tanrilarin_cagi_visual_options.json"

static func defaults() -> Dictionary:
	return {"enabled":true,"intensity":1.0,"fog":"normal","mood":"neutral"}

static func sanitize(value: Variant) -> Dictionary:
	var result := defaults()
	if not value is Dictionary:
		return result
	if value.get("enabled") is bool:
		result.enabled = value.enabled
	if value.get("intensity") is int or value.get("intensity") is float:
		var strength: float = float(value.intensity)
		if is_finite(strength): result.intensity = clampf(strength,0.25,1.5)
	if value.get("fog") in ["off","low","normal"]:
		result.fog = value.fog
	if value.get("mood") in ["neutral","warm","fear"]:
		result.mood = value.mood
	return result

static func read_settings() -> Dictionary:
	if not FileAccess.file_exists(FILE_PATH):
		return defaults()
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE_PATH))
	return sanitize(parsed)

static func save_settings(value: Dictionary) -> Error:
	var file := FileAccess.open(FILE_PATH,FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(sanitize(value)))
	file.flush()
	var err: Error = file.get_error()
	file.close()
	return err
