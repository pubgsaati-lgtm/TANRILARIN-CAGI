extends RefCounted
## Strict optional save validation; older saves without story_v2 remain valid.
const BASE = preload("res://scripts/life/LivingSchema.gd")
const TOPICS := ["conversation","gossip","book","aid","sermon","family","need"]
static func valid(value: Variant) -> bool:
	if not value is Dictionary or value.get("version")!=1: return false
	for field in ["entries","rumors","copy_jobs"]:
		if not value.get(field) is Array: return false
	for field in ["keys","dialogues","post_sermon"]:
		if not value.get(field) is Dictionary: return false
	if not BASE.integer(value.get("last_day"),-1) or not BASE.integer(value.get("serial"),0): return false
	if value.entries.size()>240 or value.keys.size()>240 or value.rumors.size()>100 or value.dialogues.size()>96 or value.post_sermon.size()>96 or value.copy_jobs.size()>12: return false
	if value.keys.size()!=value.entries.size(): return false
	for entry in value.entries:
		if not entry is Dictionary or entry.get("kind") not in TOPICS or not entry.get("key") is String or not entry.get("text") is String or not entry.get("region") in ["karakuyu","sile"] or not BASE.integer(entry.get("at")): return false
		if entry.key.length()>200 or entry.text.length()>360 or value.keys.get(entry.key)!=true: return false
	for rumor in value.rumors:
		if not rumor is Dictionary or not rumor.get("key") is String or not rumor.get("topic") is String or not rumor.get("text") is String or rumor.get("region") not in ["karakuyu","sile"] or not rumor.get("holders") is Array or not rumor.get("told") is Dictionary or not BASE.integer(rumor.get("at")): return false
		if rumor.holders.size()>24 or rumor.told.size()>576 or rumor.text.length()>200: return false
		for uid in rumor.holders:
			if not uid is String: return false
	for uid in value.dialogues:
		var dialogue: Variant = value.dialogues[uid]
		if not uid is String or not dialogue is Dictionary or not BASE.integer(dialogue.get("day")) or not BASE.integer(dialogue.get("stage",0),0,3) or dialogue.get("choice") not in ["listen","ask","followup"] or not dialogue.get("topic") is String or not dialogue.get("text") is String: return false
	for uid in value.post_sermon:
		var question: Variant = value.post_sermon[uid]
		if not uid is String or not question is Dictionary or not BASE.integer(question.get("sermon")) or not question.get("question") is String or not question.get("answered") is bool or not BASE.integer(question.get("until")): return false
	for job in value.copy_jobs:
		if not job is Dictionary or not BASE.integer(job.get("book")) or not BASE.integer(job.get("copies"),1,8) or not BASE.integer(job.get("due")) or job.get("region") not in ["karakuyu","sile"] or not job.get("scribe") is String: return false
	return true
