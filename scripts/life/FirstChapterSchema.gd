extends RefCounted

static func valid(value: Variant) -> bool:
	if not value is Dictionary: return false
	if value.is_empty(): return true
	if not value.get("letter") is bool or not value.get("done") is Array or not value.get("answers") is Dictionary: return false
	if value.done.size()>10 or value.answers.size()>256: return false
	var ids: Array = []
	ids = ["home","meet","help","learn","write","share","read","answer","sermon","follower"]
	for id in value.done:
		if id not in ids: return false
	for key in value.answers:
		if not key is String or key.length()>160 or value.answers[key] not in ["listen","dismiss"]: return false
	return true
