extends RefCounted
const C = preload("res://scripts/life/LifeCatalog.gd")
const KINDS := ["alcohol","curfew","custom","violence","theft","fasting"]
const FOOD_FILTERS := ["","food.bread","food.cooked_meat","food.cooked_fish"]
static func filter_valid(kind: String, value: Variant) -> bool:
	if not value is String: return false
	if kind=="fasting": return value in FOOD_FILTERS
	return value==""
static func defaults() -> Dictionary:
	return {"rules":{},"serial":0,"history":[],"seen":{},"rumors":[],"questions":{},"delegates":{},"editions":{},"sites":{},"greeting":"Yolun açık olsun."}
static func short_text(value: Variant, maximum: int = 500) -> bool:
	return value is String and value.length()<=maximum
static func time(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value>=0
static func rules(value: Variant) -> bool:
	if not value is Dictionary or value.size()>24: return false
	for key in value:
		var rule=value[key]
		if not short_text(key,80) or not rule is Dictionary: return false
		if not short_text(rule.get("title"),80) or rule.get("kind") not in KINDS or not rule.get("enabled") is bool or not C.integer(rule.get("start"),0,23) or not C.integer(rule.get("finish"),0,23) or not C.integer(rule.get("revision"),1): return false
		if rule.kind in ["curfew","fasting"] and rule.start==rule.finish: return false
		if not filter_valid(str(rule.kind),rule.get("item_filter","")): return false
		if not rule.get("exceptions") is Dictionary or rule.exceptions.size()>100: return false
		for uid in rule.exceptions:
			if not short_text(uid,80) or not short_text(rule.exceptions[uid],120): return false
	return true
static func valid(value: Variant) -> bool:
	if not value is Dictionary or not rules(value.get("rules")) or not C.integer(value.get("serial")) or not short_text(value.get("greeting"),60): return false
	for key in value.rules:
		if not key.begins_with("rule_") or not key.trim_prefix("rule_").is_valid_int() or int(key.trim_prefix("rule_"))<1 or int(key.trim_prefix("rule_"))>int(value.serial): return false
	for field in ["seen","questions","delegates","editions","sites"]:
		if not value.get(field) is Dictionary or value[field].size()>256: return false
		for key in value[field]:
			if not short_text(key,200): return false
	for field in ["history","rumors"]:
		if not value.get(field) is Array or value[field].size()>100: return false
		for entry in value[field]:
			if not entry is Dictionary or not time(entry.get("at")) or not short_text(entry.get("text")): return false
			if field=="rumors" and (entry.get("kind") not in ["witness","hearsay"] or not short_text(entry.get("source"),80) or not short_text(entry.get("listener"),80)): return false
	for stamp in value.seen.values():
		if not time(stamp): return false
	for question in value.questions.values():
		if not question is Dictionary or question.get("kind") not in ["question","misread","support","crisis"] or not short_text(question.get("text")) or not time(question.get("at")) or not question.get("answered") is bool: return false
	for delegate in value.delegates.values():
		if not delegate is Dictionary or delegate.get("role") not in ["spokesperson","steward","teacher"] or not C.integer(delegate.get("influence"),0,100) or not C.integer(delegate.get("last_day")) or not short_text(delegate.get("report")): return false
	for edition in value.editions.values():
		if not edition is Dictionary or not short_text(edition.get("title"),200) or not time(edition.get("at")) or not rules(edition.get("rules")) or not edition.get("pages") is Array or edition.pages.size()>100: return false
		for page in edition.pages:
			if not short_text(page,7000): return false
	for site in value.sites.values():
		if not site is Dictionary or not short_text(site.get("name"),100) or not C.integer(site.get("meaning"),0,100) or not site.get("events") is Array or site.events.size()>20: return false
		for event in site.events:
			if not event is Dictionary or not time(event.get("at")) or not short_text(event.get("text")) or not event.get("witnesses") is Array or event.witnesses.size()>100: return false
			for witness in event.witnesses:
				if not C.integer(witness,0,10000): return false
	return true
