extends RefCounted
const ACTIONS := ["listen","values","demand","close"]
const CONDITIONS := ["always","private","public","work","aid","broken_promise","event","worship","lodge"]
static func valid_rule(rule: Variant) -> bool:
	if not rule is Dictionary: return false
	if rule.has("uid"):
		if not rule.uid is String or rule.uid.length()>160 or rule.uid.split(":").size()!=2: return false
		var parts: PackedStringArray = rule.uid.split(":")
		if parts[0] not in ["karakuyu","sile"] or not parts[1].is_valid_int() or int(parts[1])<0: return false
	elif rule.get("npc") not in [1,2,8]: return false
	if rule.get("condition") not in CONDITIONS: return false
	if not rule.get("line") is String or rule.line.strip_edges().is_empty() or rule.line.length()>600: return false
	if not rule.get("replies") is Array or rule.replies.is_empty() or rule.replies.size()>4: return false
	for reply in rule.replies:
		if not reply is Dictionary or reply.get("action") not in ACTIONS: return false
		if not reply.get("text") is String or reply.text.strip_edges().is_empty() or reply.text.length()>100: return false
	return true
static func valid_state(value: Variant) -> bool:
	if not value is Dictionary or value.get("version")!=1: return false
	if not value.get("rules") is Array or value.rules.size()>64: return false
	for rule in value.rules:
		if not valid_rule(rule): return false
	if not value.get("memory") is Dictionary or value.memory.size()>1024: return false
	for uid in value.memory:
		if not uid is String or not value.memory[uid] is Array or value.memory[uid].size()>12: return false
		for entry in value.memory[uid]:
			if not entry is Dictionary or not entry.get("topic") is String or not entry.get("line") is String or entry.line.length()>2000: return false
			if not (entry.get("at") is float or entry.get("at") is int) or not is_finite(float(entry.at)) or entry.at<0: return false
	return true

# Old integer targets belonged to the original Karakuyu pilot only.
static func target_uid(rule: Dictionary) -> String:
	return str(rule.get("uid","karakuyu:"+str(int(rule.get("npc",-1)))))
static func matches(rule: Dictionary, profile: Dictionary) -> bool:
	return target_uid(rule)==str(profile.get("uid",""))
