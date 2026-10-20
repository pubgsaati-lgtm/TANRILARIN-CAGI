extends RefCounted
const C = preload("res://scripts/life/LifeCatalog.gd")
const D = preload("res://scripts/life/DoctrineSchema.gd")
static func defaults() -> Dictionary:
	return {"groups":{},"interpretations":{},"last_day":-1,"membership":""}
static func valid(value: Variant) -> bool:
	if not value is Dictionary or not C.integer(value.get("last_day"),-1,10000000) or not D.short_text(value.get("membership"),100): return false
	for field in ["groups","interpretations"]:
		if not value.get(field) is Dictionary or value[field].size()>512: return false
		for key in value[field]:
			if not D.short_text(key,100): return false
	for group in value.groups.values():
		if not group is Dictionary or not D.short_text(group.get("leader"),100) or not C.integer(group.get("treasury"),0,1000000) or group.get("priority") not in ["aid","power","tradition"] or group.get("stance") not in ["rival","neutral","friendly"] or not C.integer(group.get("relation"),0,100) or not C.integer(group.get("meeting_day"),-1,10000000): return false
	for entry in value.interpretations.values():
		if not entry is Dictionary or entry.get("priority") not in ["aid","power","tradition"] or not D.short_text(entry.get("text"),300) or not C.integer(entry.get("sermon"),0,10000000) or not entry.get("corrected") is bool or not entry.get("heard") is bool: return false
	return true
