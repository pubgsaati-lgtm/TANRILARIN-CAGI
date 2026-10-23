extends RefCounted
static func valid(value: Variant) -> bool:
	if not value is Dictionary or value.size()!=9: return false
	if value.get("mode") not in ["","dream","tomb"] or value.get("dream_choice") not in ["","listen","follow"] or value.get("outcome") not in ["","trick","presence","rumor"]: return false
	var schema = preload("res://scripts/life/ExplorationSchema.gd")
	if not schema.number(value.get("x"),45,755) or not schema.number(value.get("y"),65,460): return false
	if not schema.integer(value.get("dream_day"),-1,900000000) or not schema.integer(value.get("fear"),0,100): return false
	if not value.get("tablet") is bool or not value.get("prepared") is bool: return false
	if value.prepared and not value.tablet: return false
	if value.outcome=="presence" and not value.prepared: return false
	return true
