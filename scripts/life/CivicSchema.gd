extends RefCounted
const CHECK := preload("res://scripts/life/LivingSchema.gd")

static func numeric(value: Variant, maximum: float = 9000000000000.0) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value>=0 and value<=maximum

static func validate(state: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	var data: Dictionary = state.living
	if data.has("relationship"):
		if not data.relationship is Dictionary or not data.relationship.get("partner_uid") is String: errors.append("İlişki kaydı geçersiz")
	if data.has("teaching"):
		var teaching = data.teaching
		if not teaching is Dictionary or not teaching.get("knowledge") is Dictionary or not teaching.get("studied") is Dictionary or not CHECK.integer(teaching.get("taught")):
			errors.append("Ders ilerlemesi geçersiz")
		else:
			for value in teaching.knowledge.values():
				if not CHECK.integer(value,0,100): errors.append("Bilgi seviyesi geçersiz")
			for value in teaching.studied.values():
				if not CHECK.integer(value): errors.append("Çalışma tarihi geçersiz")
	if data.has("career"):
		var career = data.career
		if not career is Dictionary or not career.get("contract") is Dictionary or not CHECK.integer(career.get("completed")):
			errors.append("Meslek kaydı geçersiz")
		elif not career.contract.is_empty():
			var contract: Dictionary = career.contract
			if contract.has("miss_limit") and not CHECK.integer(contract.miss_limit,1,5): errors.append("Görev ihmal sınırı geçersiz")
			if contract.get("region") not in ["karakuyu","sile"] or not contract.get("venue") is String or not numeric(contract.get("accepted")) or not CHECK.integer(contract.get("paid")) or not CHECK.integer(contract.get("missed"),0,5): errors.append("İmamlık sözleşmesi geçersiz")
	if data.get("career",{}).has("rewards") and not preload("res://scripts/life/CareerRewards.gd").valid(data.career.rewards): errors.append("Görev ödülleri geçersiz")
	if data.has("worship"):
		var worship = data.worship
		if not worship is Dictionary or not worship.get("venues") is Dictionary or not worship.get("planned") is Dictionary:
			errors.append("İbadet takvimi geçersiz")
		else:
			if not worship.get("explicit_venues",{}) is Dictionary:
				errors.append("Invalid explicit worship venues")
			else:
				for region in worship.get("explicit_venues",{}):
					if region not in ["karakuyu","sile"] or not worship.explicit_venues[region] is bool: errors.append("Invalid explicit worship venue")
			for region in worship.venues:
				if region not in ["karakuyu","sile"] or not worship.venues[region] is String: errors.append("İbadet mekânı geçersiz")
			for value in worship.planned.values():
				if not value is bool: errors.append("İbadet gün kaydı geçersiz")
	for meeting in state.meetings.values():
		if not meeting is Dictionary: continue
		if meeting.has("lesson"):
			if not meeting.lesson is String or not meeting.get("lesson_definition") is Dictionary or not meeting.get("lesson_applied") is bool or not CHECK.integer(meeting.get("duration"),30,180) or not numeric(meeting.get("teaching_minutes"),180):
				errors.append("Ders etkinliği geçersiz")
			else:
				var definition: Dictionary = meeting.lesson_definition
				if not definition.get("name") is String or not CHECK.integer(definition.get("gain"),1,10): errors.append("Ders sonucu geçersiz")
			if meeting.has("student_minutes"):
				if not meeting.student_minutes is Dictionary: errors.append("Öğrenci katılım kaydı geçersiz")
				else:
					for value in meeting.student_minutes.values():
						if not numeric(value,180): errors.append("Öğrenci katılım süresi geçersiz")
		if meeting.has("worship"):
			if not meeting.worship is String or not meeting.get("worship_applied") is bool or not CHECK.integer(meeting.get("duration"),15,45) or not CHECK.integer(meeting.get("worship_wage"),1,10) or not numeric(meeting.get("worship_minutes"),45): errors.append("İbadet etkinliği geçersiz")
	return errors
