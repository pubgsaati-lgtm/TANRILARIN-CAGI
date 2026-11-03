extends RefCounted
static func number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value>=0 and value<9000000000000
static func valid(value: Variant) -> bool:
	if not value is Dictionary: return false
	for field in ["gardens","reputation","offers","scene","returning"]:
		if not value.get(field) is Dictionary or value[field].size()>256: return false
	for field in ["party","letters"]:
		if not value.get(field) is Array: return false
	if value.party.size()>10 or value.letters.size()>48: return false
	if not number(value.get("last_letter")) or not number(value.get("last_scene")): return false
	for uid in value.party:
		if not uid is String: return false
	for uid in value.returning:
		if not uid is String or not number(value.returning[uid]): return false
	for id in value.gardens:
		var plot=value.gardens[id]
		if not id is String or not plot is Dictionary or plot.get("crop") not in ["food.tomato","core.herb"]: return false
		for field in ["last","progress","water_until","rate"]:
			if not number(plot.get(field)): return false
		if plot.progress>2880 or plot.rate>1: return false
	for uid in value.reputation:
		var entry=value.reputation[uid]
		if not uid is String or not entry is Dictionary or not entry.get("days") is Dictionary or entry.days.size()>3: return false
		for kind in ["meal","listened","dismissed"]:
			if not number(entry.get(kind)) or entry[kind]>100: return false
		for day in entry.days.values():
			if not number(day): return false
	for uid in value.offers:
		var offer=value.offers[uid]
		if not uid is String or not offer is Dictionary: return false
		if offer.get("role") not in ["cook","host","messenger"] or not offer.get("closed") is bool or not number(offer.get("until")): return false
	for letter in value.letters:
		if not letter is Dictionary: return false
		for field in ["uid","name","text"]:
			if not letter.get(field) is String or letter[field].length()>400: return false
		if not number(letter.get("due")) or not letter.get("delivered") is bool: return false
	if not value.scene.is_empty():
		if not value.scene.get("first") is String or not value.scene.get("second") is String or not number(value.scene.get("until")): return false
	return true
