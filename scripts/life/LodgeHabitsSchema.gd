extends RefCounted
static func validate(root: Dictionary) -> Array[String]:
	var errors: Array[String]=[]
	if not root.has("lodge_habits"): return errors
	var data=root.lodge_habits
	if not data is Dictionary: return ["Dergâh sosyal kaydı geçersiz"]
	if not data.get("regulars") is Dictionary or data.regulars.size()>128: return ["Müdavim kaydı geçersiz"]
	for key in data.regulars:
		var item=data.regulars[key]
		if not key is String or key.length()>320 or not item is Dictionary: errors.append("Müdavim kimliği geçersiz"); continue
		if not item.get("seat") is String or item.seat.length()>200 or item.get("mood") not in ["neutral","pleased","angry","curious"]: errors.append("Müdavim tercihi geçersiz")
		if item.has("response_day") and (not number(item.response_day) or float(item.response_day)<0): errors.append("Cevap günü geçersiz")
		if item.has("response_topic") and (not item.response_topic is String or item.response_topic.length()>100): errors.append("Cevap konusu geçersiz")
		for field in ["day","visits","referred_day"]:
			if not number(item.get(field)) or float(item[field])< -1 or float(item[field])>10000000: errors.append("Müdavim zamanı geçersiz")
	for pair in [["referrals",16],["confidence",32]]:
		if not data.get(pair[0]) is Array or data[pair[0]].size()>pair[1]: errors.append("Sosyal kayıt sınırı geçersiz"); return errors
	for item in data.referrals:
		if not item is Dictionary: errors.append("Davet geçersiz"); continue
		for field in ["host","friend","region","venue"]:
			if not item.get(field) is String or item[field].length()>200: errors.append("Davet kimliği geçersiz")
		for field in ["due","retry"]:
			if not number(item.get(field)) or float(item[field])<0: errors.append("Davet zamanı geçersiz")
	for item in data.confidence:
		if not item is Dictionary: errors.append("Tanıklık geçersiz"); continue
		if not item.get("speaker") is String or not item.get("text") is String or item.text.length()>180 or not number(item.get("day")): errors.append("Tanıklık içeriği geçersiz")
		for field in ["witnesses","heard"]:
			if not item.get(field) is Array or item[field].size()>128: errors.append("Tanık listesi geçersiz"); continue
			for uid in item[field]:
				if not uid is String or uid.length()>200: errors.append("Tanık kimliği geçersiz")
	if data.has("reactions"):
		if not data.reactions is Dictionary or data.reactions.size()>128: errors.append("Sohbet tepkileri geçersiz")
		else:
			for event in data.reactions.values():
				if not event is Dictionary: errors.append("Sohbet tepkisi geçersiz"); continue
				if not event.get("uid") is String or not event.get("venue") is String or event.get("mood") not in ["pleased","angry","curious"] or not number(event.get("wait")) or float(event.wait)<0 or float(event.wait)>8: errors.append("Sohbet tepkisi geçersiz")
	return errors
static func number(value) -> bool:
	return (value is int or value is float) and is_finite(float(value))
