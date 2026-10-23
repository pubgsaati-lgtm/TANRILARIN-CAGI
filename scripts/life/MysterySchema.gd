extends RefCounted
const CONTENT = preload("res://scripts/life/MysteryCatalog.gd")
static func valid(value: Variant) -> bool:
	if not value is Dictionary or value.size() not in [9,10]: return false
	if value.get("mode") not in ["","dream","tomb","region"] or value.get("dream_choice") not in ["","listen","follow","question"] or value.get("outcome") not in ["","trick","presence","rumor"]: return false
	var schema = preload("res://scripts/life/ExplorationSchema.gd")
	if not schema.number(value.get("x"),45,755) or not schema.number(value.get("y"),65,460): return false
	if not schema.integer(value.get("dream_day"),-1,900000000) or not schema.integer(value.get("fear"),0,100): return false
	if not value.get("tablet") is bool or not value.get("prepared") is bool: return false
	if value.prepared and not value.tablet: return false
	if value.outcome=="presence" and not value.prepared: return false
	if value.has("expanded"):
		if not expanded_valid(value.expanded): return false
	elif value.size()!=9 or value.mode=="region": return false
	return true
static func ledger(value: Variant, ids: Array, choices: Array) -> bool:
	if not value is Dictionary or value.size()>ids.size(): return false
	for key in value:
		if key not in ids or value[key] not in choices: return false
	return true
static func expanded_valid(value: Variant) -> bool:
	if not value is Dictionary or value.size()!=10: return false
	if not CONTENT.integer(value.get("dream_count"),0,900000000) or value.get("dream_id") not in CONTENT.DREAMS or value.get("region") not in CONTENT.REGIONS or not CONTENT.integer(value.get("room"),0,2): return false
	if value.get("selected")!="" and value.get("selected") not in CONTENT.RITUALS: return false
	if not ledger(value.get("dreams"),CONTENT.DREAMS,["listen","follow","question"]): return false
	if not ledger(value.get("encounters"),CONTENT.ENCOUNTERS,["gentle","investigate","force"]): return false
	if not ledger(value.get("rituals"),CONTENT.RITUALS,["success","failure"]): return false
	if not value.get("preparation") is Dictionary or value.preparation.size()>8: return false
	for key in value.preparation:
		var amount = value.preparation[key]
		if key not in CONTENT.RITUALS or not (amount is int or amount is float) or not is_finite(amount) or amount<0 or amount>120: return false
	if not value.get("evidence") is Array or value.evidence.size()>12: return false
	var seen: Array = []
	for key in value.evidence:
		if not key is String or key in seen: return false
		var bits: PackedStringArray = key.split(":")
		if bits.size()!=2 or bits[0] not in CONTENT.REGIONS or bits[1] not in ["0","1","2"]: return false
		seen.append(key)
		if bits[1]!="0" and bits[0]+":"+str(int(bits[1])-1) not in value.evidence: return false
	if int(value.room)>0 and str(value.region)+":"+str(int(value.room)-1) not in value.evidence: return false
	return true
