extends RefCounted

const SAFE := preload("res://scripts/life/SaveStore.gd")
const KINDS := ["item","shop","recipe","status","call","request","property","region","effect"]
const OPERATIONS := ["heal","rain","nightmare","fire"]
var entries: Dictionary = {}
var errors: Array[String] = []

static func integer(value: Variant, minimum: int = 0, maximum: int = 1000000) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value >= minimum and value <= maximum and floorf(float(value)) == float(value)

func validate(definitions: Array) -> Array[String]:
	var problems: Array[String] = []
	var pool: Dictionary = entries.duplicate(true)
	for definition in definitions:
		if not definition is Dictionary or not SAFE.valid(definition):
			problems.append("Tanım: geçersiz veri")
			continue
		var identifier = definition.get("id")
		if not identifier is String or identifier.is_empty() or pool.has(identifier):
			problems.append("id: eksik veya yinelenen kimlik")
			continue
		pool[identifier] = definition
	for definition in definitions:
		if not definition is Dictionary: continue
		var prefix := str(definition.get("id","?"))+": "
		if definition.get("kind") not in KINDS: problems.append(prefix+"kind desteklenmiyor")
		if not definition.get("name") is String or str(definition.get("name","")).is_empty(): problems.append(prefix+"name gerekli")
		for field in ["minutes","price","stock","amount","duration","chance"]:
			if definition.has(field) and not integer(definition[field]): problems.append(prefix+field+" geçersiz")
		if definition.get("kind") == "effect" and definition.get("operation") not in OPERATIONS:
			problems.append(prefix+"operation desteklenmiyor")
		if definition.get("kind") == "recipe":
			if not integer(definition.get("minutes"),1): problems.append(prefix+"minutes gerekli")
			if not pool.has(definition.get("output","")) or pool.get(definition.get("output",""),{}).get("kind") != "item": problems.append(prefix+"output referansı eksik")
			var inputs = definition.get("inputs")
			if not inputs is Dictionary or inputs.is_empty():
				problems.append(prefix+"inputs gerekli")
			else:
				for identifier in inputs:
					if pool.get(identifier,{}).get("kind") != "item" or not integer(inputs[identifier],1): problems.append(prefix+"inputs referansı/miktarı geçersiz")
	return problems

func load_directory(path: String) -> bool:
	var directory := DirAccess.open(path)
	if directory == null:
		errors.append(path+": klasör bulunamadı")
		return false
	var definitions: Array = []
	var files := directory.get_files()
	files.sort()
	for filename in files:
		if not filename.ends_with(".json"): continue
		var parser := JSON.new()
		if parser.parse(FileAccess.get_file_as_string(path.path_join(filename))) != OK:
			errors.append(filename+": JSON satır "+str(parser.get_error_line()))
			return false
		if not parser.data is Dictionary or parser.data.get("schema_version") != 1 or not parser.data.get("entries") is Array:
			errors.append(filename+": şema geçersiz")
			return false
		definitions.append_array(parser.data.entries)
	var problems := validate(definitions)
	if not problems.is_empty():
		for problem in problems: errors.append(path+": "+problem)
		return false
	for definition in definitions: entries[definition.id] = definition.duplicate(true)
	return true
