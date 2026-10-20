extends RefCounted

const CATEGORIES := ["prophecy","spell","material","ritual","offering"]
const STEPS := ["gather","draw_symbol","light_candles","wait","offer","sacrifice"]
const EVENTS := ["rain","snow","brawl","follower_join","shrine_built","wealth","follower_leave"]
const RESOURCES := ["coins","wood","stone","mana"]
var entries: Dictionary = {}
var errors: Array[String] = []

static func integer(value, minimum: int = 0, maximum: int = 1000000) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) == floorf(float(value)) and float(value) >= minimum and float(value) <= maximum

func load_directory(path: String) -> bool:
	var directory = DirAccess.open(path)
	if directory == null:
		errors.append(path+": klasör okunamadı")
		return false
	var files: PackedStringArray = directory.get_files()
	files.sort()
	var valid: bool = true
	for filename in files:
		if not filename.ends_with(".json"):
			continue
		var parser = JSON.new()
		var source: String = path.path_join(filename)
		if parser.parse(FileAccess.get_file_as_string(source)) != OK or not parser.data is Dictionary:
			errors.append(source+": geçersiz JSON nesnesi")
			valid = false
		elif not load_pack(parser.data,source):
			valid = false
	return valid

func load_pack(data: Dictionary, source: String) -> bool:
	var prefix = data.get("pack_id","")
	if data.get("schema_version") != 1 or not prefix is String or prefix.is_empty() or not data.get("entries") is Array:
		errors.append(source+": schema_version/pack_id/entries geçersiz")
		return false
	var candidate: Dictionary = entries.duplicate()
	for entry in data.entries:
		if not entry is Dictionary or not entry.get("id") is String or not entry.id.begins_with(prefix+".") or candidate.has(entry.id):
			errors.append(source+": eksik, yinelenen veya paket dışı id")
			return false
		candidate[entry.id] = entry
	for entry in data.entries:
		var reason: String = validate_definition(entry,candidate)
		if not reason.is_empty():
			errors.append("%s / %s: %s" % [source,entry.id,reason])
			return false
	for entry in data.entries:
		entries[entry.id] = entry.duplicate(true)
	return true

func get_entry(id: String) -> Dictionary:
	return entries.get(id,{}).duplicate(true)

func query(category: String, search: String, offset: int, limit: int) -> Array:
	var result: Array = []
	var skipped: int = 0
	for entry in entries.values():
		if not category.is_empty() and entry.category != category:
			continue
		if not search.is_empty() and not (str(entry.name)+" "+str(entry.id)).to_lower().contains(search.to_lower()):
			continue
		if skipped < maxi(0,offset):
			skipped += 1
			continue
		if result.size() >= clampi(limit,1,100):
			break
		result.append(entry.duplicate(true))
	return result

func resource_exists(id: String, pool: Dictionary) -> bool:
	return id in RESOURCES or (pool.has(id) and pool[id].get("category") == "material")

func validate_costs(costs, pool: Dictionary = entries) -> String:
	if not costs is Array or costs.size() > 64:
		return "costs: en fazla 64 kayıt gerekli"
	for cost in costs:
		if not cost is Dictionary or not cost.get("resource") is String or not resource_exists(cost.resource,pool) or not integer(cost.get("amount"),1,10000):
			return "costs: resource/amount geçersiz"
	return ""

func validate_conditions(conditions) -> String:
	if not conditions is Array or conditions.size() > 64:
		return "conditions: liste gerekli"
	for condition in conditions:
		if not condition is Dictionary:
			return "conditions: nesne gerekli"
		match condition.get("type",""):
			"season":
				if condition.get("value") not in ["İlkbahar","Yaz","Sonbahar","Kış"]: return "season.value geçersiz"
			"place":
				if condition.get("value") not in ["meeting","shrine","forest"]: return "place.value geçersiz"
			"hour":
				if not integer(condition.get("min"),0,23) or not integer(condition.get("max"),0,23): return "hour min/max geçersiz"
			"participants":
				if not integer(condition.get("min"),0,10): return "participants.min geçersiz"
			"weather":
				if condition.get("axis") not in ["rain","snowfall","wind"]: return "weather.axis geçersiz"
				for field in ["min","max"]:
					var value = condition.get(field)
					if not (value is int or value is float) or not is_finite(float(value)) or value < 0 or value > 1: return "weather min/max geçersiz"
				if condition.min > condition.max: return "weather aralığı ters"
			_: return "bilinmeyen condition.type"
	return ""

func validate_effects(effects, pool: Dictionary = entries) -> String:
	if not effects is Array or effects.size() > 64:
		return "effects: liste gerekli"
	for effect in effects:
		if not effect is Dictionary: return "effects: nesne gerekli"
		match effect.get("type",""):
			"resource":
				if not effect.get("resource") is String or not resource_exists(effect.resource,pool) or not integer(effect.get("amount"),1,10000): return "effect resource/amount geçersiz"
			"fame","respect","memory":
				if not integer(effect.get("amount"),-100,100): return "effect amount geçersiz"
				if effect.type == "memory" and (not effect.get("text") is String or effect.text.length() > 500): return "memory.text geçersiz"
			"vision":
				if not effect.get("text") is String or effect.text.is_empty() or effect.text.length() > 2000: return "vision.text geçersiz"
			"unlock":
				if not effect.get("id") is String or not pool.has(effect.id): return "unlock.id referansı eksik"
			_: return "bilinmeyen effect.type"
	return ""

func validate_definition(entry: Dictionary, pool: Dictionary = entries) -> String:
	if not entry.get("id") is String or entry.id.is_empty() or entry.get("category") not in CATEGORIES: return "id/category geçersiz"
	if not entry.get("name") is String or entry.name.is_empty() or entry.name.length() > 80 or not entry.get("description","") is String: return "name/description geçersiz"
	for field in ["locked"]:
		if entry.has(field) and not entry[field] is bool: return field+": bool gerekli"
	var reason: String = validate_costs(entry.get("costs",[]),pool)
	if not reason.is_empty(): return reason
	reason = validate_conditions(entry.get("conditions",[]))
	if not reason.is_empty(): return reason
	for field in ["effects","failure_effects"]:
		reason = validate_effects(entry.get(field,[]),pool)
		if not reason.is_empty(): return field+": "+reason
	if entry.category == "prophecy":
		if entry.get("event") not in EVENTS or not integer(entry.get("target",1),1,10000): return "event/target geçersiz"
		if entry.event != "wealth" and entry.get("target",1) != 1: return "target: yalnızca wealth için birden büyük olabilir"
	if entry.category in ["spell","offering"] and not integer(entry.get("cooldown",60),1,1440): return "cooldown geçersiz"
	if entry.category == "ritual":
		if not entry.get("steps") is Array or entry.steps.is_empty() or entry.steps.size() > 64: return "steps: 1–64 adım gerekli"
		if not integer(entry.get("base_chance",70),10,90) or not integer(entry.get("sacrifices",0),0,10): return "chance/sacrifices geçersiz"
		var sacrifices: int = 0
		for index in range(entry.steps.size()):
			var step = entry.steps[index]
			if not step is Dictionary or step.get("type") not in STEPS: return "bilinmeyen step.type"
			if (index == 0 and step.type != "gather") or (index > 0 and step.type == "gather"): return "gather yalnızca ilk adım olmalı"
			if step.type == "wait" and not integer(step.get("minutes"),1,1440): return "wait.minutes geçersiz"
			if step.type == "sacrifice": sacrifices += 1
			reason = validate_costs(step.get("costs",[]),pool)
			if not reason.is_empty(): return "step "+reason
			reason = validate_conditions(step.get("conditions",[]))
			if not reason.is_empty(): return "step "+reason
		if (sacrifices == 0 and entry.get("sacrifices",0) != 0) or (sacrifices == 1 and entry.get("sacrifices",0) == 0) or sacrifices > 1: return "sacrifice adımı/rol sayısı uyumsuz"
	return ""
