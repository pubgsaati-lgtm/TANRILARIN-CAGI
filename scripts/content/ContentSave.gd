extends RefCounted

static func encode(runtime: Dictionary) -> Dictionary:
	var result: Dictionary = runtime.duplicate(true)
	result["schema_version"] = 1
	return result

static func decode(saved: Dictionary, catalog) -> Dictionary:
	var result: Dictionary = {"inventory":{},"unlocked":{},"recipes":{},"cooldowns":{},"runner":{},"vision":"","errors":[]}
	if saved.is_empty(): return result
	if saved.get("schema_version") != 1:
		result.errors.append("Bilinmeyen içerik kayıt sürümü; içerik ilerlemesi yüklenmedi.")
		return result
	for field in ["inventory","unlocked","recipes","cooldowns"]:
		if not saved.get(field,{}) is Dictionary:
			result.errors.append(field+": geçersiz kayıt")
			continue
		for key in saved.get(field,{}):
			var value = saved[field][key]
			var valid: bool = key is String
			match field:
				"inventory": valid = valid and catalog.resource_exists(key,catalog.entries) and key not in catalog.RESOURCES and catalog.integer(value)
				"unlocked": valid = valid and catalog.entries.has(key) and value is bool
				"recipes": valid = valid and value is Dictionary and value.get("id") == key and value.get("category") == "ritual" and catalog.validate_definition(value).is_empty()
				"cooldowns": valid = valid and number(value)
			if valid: result[field][key] = value.duplicate(true) if value is Dictionary else value
			else: result.errors.append(field+": geçersiz kayıt atlandı: "+str(key))
	if saved.get("vision","") is String: result.vision = saved.get("vision","").left(2000)
	var state = saved.get("runner",{})
	if not state is Dictionary:
		result.errors.append("Ayinin kaydı geçersiz; iptal edildi.")
	elif not state.is_empty():
		var reason: String = validate_runner(state,catalog)
		if not reason.is_empty(): result.errors.append("Ayin iptal edildi: "+reason)
		else:
			result.runner = state.duplicate(true)
			for field in ["participants","sacrifices"]:
				var normalized: Array[int] = []
				for value in state[field]: normalized.append(int(value))
				result.runner[field] = normalized
	return result

static func number(value) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value >= 0 and value <= 1000000000

static func validate_runner(state: Dictionary, catalog) -> String:
	if not state.get("definition") is Dictionary or not catalog.validate_definition(state.definition).is_empty() or state.definition.get("category") != "ritual": return "tarif veya işlem desteklenmiyor"
	if state.get("status") not in ["scheduled","gathering","performing","succeeded","failed"]: return "durum geçersiz"
	if not catalog.integer(state.get("id"),1) or not catalog.integer(state.get("index"),0,state.definition.steps.size()): return "kimlik/adım geçersiz"
	if not catalog.integer(state.get("roll"),0,99) or not catalog.integer(state.get("chance",10),10,90): return "olasılık geçersiz"
	for field in ["due","expires"]:
		if not number(state.get(field)): return field+" geçersiz"
	if state.expires < state.due or state.get("place") not in ["meeting","shrine","forest"]: return "zaman/mekân geçersiz"
	for field in ["sacrificed","symbol","candles"]:
		if not state.get(field) is bool: return field+" geçersiz"
	var seen: Array[int] = []
	for field in ["participants","sacrifices"]:
		if not state.get(field) is Array: return field+" listesi geçersiz"
		for value in state[field]:
			if not catalog.integer(value,0,100000) or seen.has(int(value)): return "kişi kimliği geçersiz veya yineleniyor"
			seen.append(int(value))
	if state.participants.is_empty() or state.participants.size() > 5 or state.sacrifices.size() != int(state.definition.get("sacrifices",0)): return "rol sayıları geçersiz"
	if state.status in ["scheduled","gathering","performing"] and state.index >= state.definition.steps.size(): return "aktif adım eksik"
	if state.status in ["scheduled","gathering"] and state.index != 0: return "toplanma adımı geçersiz"
	if state.status == "performing" and state.index == 0: return "tören henüz başlamamış"
	if state.status == "succeeded" and state.index != state.definition.steps.size(): return "tamamlanma kaydı geçersiz"
	var receipts: Dictionary = {"sacrificed":false,"symbol":false,"candles":false}
	for index in range(int(state.index)):
		match state.definition.steps[index].type:
			"sacrifice": receipts.sacrificed = true
			"draw_symbol": receipts.symbol = true
			"light_candles": receipts.candles = true
	for field in receipts:
		if state[field] != receipts[field]: return "adım/tüketim kaydı tutarsız: "+field
	if state.has("wait_until"):
		if not number(state.wait_until) or state.index >= state.definition.steps.size() or state.definition.steps[int(state.index)].type != "wait": return "bekleme geçersiz"
	return ""
