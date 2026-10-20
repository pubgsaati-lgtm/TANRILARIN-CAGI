extends RefCounted
static func defaults() -> Dictionary:
	return {"version":1,"grain_stage":0,"repair_stage":0,"feast_stage":0,"evidence":false,"mill_repaired":false,"ready_at":0.0,"feast_day":0}

static func valid(value: Variant) -> bool:
	if not value is Dictionary or value.get("version")!=1: return false
	for field in ["grain_stage","repair_stage","feast_stage","feast_day"]:
		var number = value.get(field)
		var maximum: int = {"grain_stage":3,"repair_stage":5,"feast_stage":3,"feast_day":9000000}[field]
		if not (number is int or number is float) or not is_finite(float(number)) or number<0 or number>maximum or float(number)!=floorf(float(number)): return false
	for field in ["evidence","mill_repaired"]:
		if not value.get(field) is bool: return false
	var time = value.get("ready_at")
	if not (time is int or time is float) or not is_finite(float(time)) or time<0: return false
	if value.grain_stage>=2 and not value.evidence: return false
	if value.mill_repaired!=(value.repair_stage>=4): return false
	if value.grain_stage==3 and not value.mill_repaired: return false
	if value.feast_stage>=2 and not value.mill_repaired: return false
	return true
