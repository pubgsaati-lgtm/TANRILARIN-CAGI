extends RefCounted
static func valid(data: Variant) -> bool:
	if not data is Dictionary: return false
	for field in ["active","rewarded","witnesses"]:
		if not data.get(field) is Dictionary: return false
	for field in ["rewarded","witnesses"]:
		for key in data[field]:
			if not key is String or not preload("res://scripts/life/LivingSchema.gd").integer(data[field][key]): return false
	var active: Dictionary = data.active
	if active.is_empty(): return true
	if active.has("floor") and not preload("res://scripts/life/LivingSchema.gd").integer(active.floor,0,7): return false
	for field in ["venue","region","mat"]:
		if not active.get(field) is String or active[field].is_empty(): return false
	for field in ["x","y","last","minutes"]:
		var value: Variant = active.get(field)
		if not (value is int or value is float) or not is_finite(float(value)) or value<0: return false
	return active.minutes<30
