extends RefCounted

static func valid(value: Variant, depth: int = 0) -> bool:
	if depth > 64: return false
	if value is float: return is_finite(value)
	if value is Dictionary:
		for key in value:
			if not key is String or not valid(value[key],depth+1): return false
		return true
	if value is Array:
		for item in value:
			if not valid(item,depth+1): return false
		return true
	return value == null or value is String or value is int or value is bool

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
