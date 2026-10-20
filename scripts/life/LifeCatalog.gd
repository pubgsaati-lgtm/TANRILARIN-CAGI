extends RefCounted

const SAFE := preload("res://scripts/life/SaveStore.gd")
const KINDS := ["item","shop","recipe","status","call","request","property","region","effect"]
const OPERATIONS := ["heal","rain","nightmare","fire","assault"]
var entries: Dictionary = {}
var errors: Array[String] = []

func query(kind: String, search: String = "", offset: int = 0, limit: int = 25) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var needle := search.replace("İ","i").to_lower()
	var skipped := 0
	var identifiers: Array = entries.keys()
	identifiers.sort()
	for identifier in identifiers:
		var entry: Dictionary = entries[identifier]
		if not kind.is_empty() and entry.kind != kind: continue
		if not needle.is_empty() and not (str(entry.name)+" "+str(identifier)).replace("İ","i").to_lower().contains(needle): continue
		if skipped < maxi(0,offset):
			skipped += 1
			continue
		found.append(entry.duplicate(true))
		if found.size() >= clampi(limit,1,100): break
	return found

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
		match definition.get("kind",""):
			"item":
				var nutrition = definition.get("nutrition",{})
				if not nutrition is Dictionary: problems.append(prefix+"nutrition nesne olmalı")
				else:
					for field in nutrition:
						if field not in ["hunger","thirst"] or not integer(nutrition[field],1,100): problems.append(prefix+"nutrition alanı/miktarı geçersiz")
			"region":
				if not integer(definition.get("population"),1,10): problems.append(prefix+"population: 1–10 gerekli")
			"shop":
				if pool.get(definition.get("region",""),{}).get("kind") != "region": problems.append(prefix+"region referansı eksik")
				for axis in ["x","y"]:
					if not integer(definition.get(axis),0,2496 if axis == "x" else 1664): problems.append(prefix+axis+" geçersiz")
				var goods = definition.get("goods")
				if not goods is Dictionary or goods.is_empty(): problems.append(prefix+"goods gerekli")
				else:
					for item in goods:
						if pool.get(item,{}).get("kind") != "item" or not goods[item] is Dictionary:
							problems.append(prefix+"goods referansı/verisi geçersiz")
							continue
						var price: Dictionary = goods[item]
						if not integer(price.get("buy"),1,10000) or not integer(price.get("sell"),0,10000) or not integer(price.get("stock"),0,100000): problems.append(prefix+"goods fiyat/stok geçersiz")
						elif price.sell >= price.buy: problems.append(prefix+"satış fiyatı alıştan düşük olmalı")
			"call":
				if definition.get("need") not in ["health","money","food"]: problems.append(prefix+"need desteklenmiyor")
				if not definition.get("phrases") is Array or definition.phrases.is_empty(): problems.append(prefix+"phrases gerekli")
				else:
					for phrase in definition.phrases:
						if not phrase is String or phrase.is_empty(): problems.append(prefix+"phrase metin olmalı")
			"effect":
				if not definition.get("methods",["direct"]) is Array: problems.append(prefix+"methods liste olmalı")
				else:
					for method in definition.get("methods",["direct"]):
						if method not in ["direct","ritual","delayed","follower"]: problems.append(prefix+"method desteklenmiyor")
				for field in ["preparation","delay"]:
					if definition.has(field) and not integer(definition[field],1,14400): problems.append(prefix+field+" geçersiz")
				if not integer(definition.get("mana"),0,100) or not integer(definition.get("chance"),0,100) or not integer(definition.get("duration"),0,14400): problems.append(prefix+"mana/chance/duration geçersiz")
				if not definition.get("costs") is Dictionary: problems.append(prefix+"costs gerekli")
				else:
					for item in definition.costs:
						if pool.get(item,{}).get("kind") != "item" or not integer(definition.costs[item],1,10000): problems.append(prefix+"costs referansı/miktarı geçersiz")
			"request":
				if definition.get("need") not in ["money","food","health"] or not integer(definition.get("target"),1,100): problems.append(prefix+"request need/target geçersiz")
			"property":
				if pool.get(definition.get("region",""),{}).get("kind") != "region": problems.append(prefix+"region referansı eksik")
				for axis in ["x","y"]:
					if not integer(definition.get(axis),100,2350 if axis == "x" else 1500): problems.append(prefix+axis+" geçersiz")
				for field in ["owners","residents"]:
					if not definition.get(field) is Array: problems.append(prefix+field+" liste gerekli")
					else:
						for person in definition[field]:
							if not integer(person,-1,9): problems.append(prefix+field+" kimlik geçersiz")
				if not definition.get("built",true) is bool: problems.append(prefix+"built bool gerekli")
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
