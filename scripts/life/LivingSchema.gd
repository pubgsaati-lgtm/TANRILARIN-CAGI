extends RefCounted

static func defaults() -> Dictionary:
	return {"version":1,"deaths":{},"powers":{"cinni":0,"ilahi":0},"cooldowns":{}}

static func integer(value: Variant, minimum: int = 0, maximum: int = 9000000000000) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value>=minimum and value<=maximum and float(value)==floorf(float(value))

static func valid_stock(person: Dictionary) -> bool:
	for field in ["effective_work","condition_work_credit"]:
		if person.has(field) and (not (person[field] is int or person[field] is float) or not is_finite(float(person[field])) or person[field]<0 or person[field]>9000000000000): return false
	for field in ["daily_meal","daily_purchase","daily_metabolism"]:
		if person.has(field) and not integer(person[field],0): return false
	if person.has("daily_action") and not person.daily_action is String: return false
	if person.has("bonds"):
		if not person.bonds is Dictionary or person.bonds.size()>64: return false
		for uid in person.bonds:
			var bond = person.bonds[uid]
			if not uid is String or not bond is Dictionary: return false
			if not integer(bond.get("affinity"),-100,100) or not integer(bond.get("day"),0) or bond.get("kind") not in ["neighbor","friend","enemy","family","partner"]: return false
	if person.has("age") and not integer(person.age,0,10000): return false
	if person.has("birth_day") and not integer(person.birth_day,-9000000000000,9000000000000): return false
	if person.has("guardian_uid") and not person.guardian_uid is String: return false
	if person.has("partner_uid") and not person.partner_uid is String: return false
	if person.has("romance_interest") and not person.romance_interest is bool: return false
	if person.has("romance_retry_at") and (not (person.romance_retry_at is int or person.romance_retry_at is float) or not is_finite(float(person.romance_retry_at)) or person.romance_retry_at<0): return false
	if person.has("parents"):
		if not person.parents is Array: return false
		for uid in person.parents:
			if not uid is String: return false
	if person.has("birth_due") and (not (person.birth_due is int or person.birth_due is float) or not is_finite(float(person.birth_due)) or person.birth_due<0): return false
	if person.has("education"):
		if not person.education is Dictionary: return false
		for value in person.education.values():
			if not integer(value,0,100): return false
	if person.has("escort_mode") and person.escort_mode not in ["follow","wait"]: return false
	if person.has("escort_region") and person.escort_region not in ["karakuyu","sile"]: return false
	if not person.has("personal_stock"): return true
	if not person.personal_stock is Dictionary: return false
	for item in person.personal_stock:
		if not item is String or not integer(person.personal_stock[item]): return false
	return true

static func validate(data: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	if data.is_empty(): return errors
	if data.has("village_continuity") and not preload("res://scripts/life/VillageContinuitySchema.gd").valid(data.village_continuity): errors.append("Köy yaşamı kaydı geçersiz.")
	if data.get("version")!=1: errors.append("living sürümü geçersiz")
	if data.has("workplace_staff") and not preload("res://scripts/life/WorkplaceStaffSchema.gd").valid(data.workplace_staff): errors.append("İş yeri personeli kaydı geçersiz.")
	if data.has("personal_prayer") and not preload("res://scripts/life/PersonalPrayerSchema.gd").valid(data.personal_prayer): errors.append("Bireysel ibadet kaydı geçersiz.")
	if data.has("faith_books") and not preload("res://scripts/life/FaithBooksSchema.gd").valid(data.faith_books): errors.append("İnanç kitapları kaydı geçersiz.")
	if data.has("knowledge") and not preload("res://scripts/life/KnowledgeProgression.gd").valid(data.knowledge): errors.append("Öğrenme kaydı geçersiz.")
	if data.has("alchemy") and not preload("res://scripts/life/AlchemyHealer.gd").valid(data.alchemy): errors.append("Şifacılık kaydı geçersiz.")
	if data.has("exploration") and not preload("res://scripts/life/ExplorationSchema.gd").valid(data.exploration): errors.append("Keşif kaydı geçersiz.")
	if data.has("history") and not preload("res://scripts/life/CommunityHistory.gd").valid(data.history): errors.append("Tarihçe kaydı geçersiz.")
	if data.has("politics") and not preload("res://scripts/life/BeliefPoliticsSchema.gd").valid(data.politics): errors.append("İnanç grupları kaydı geçersiz.")
	if data.has("leadership") and not preload("res://scripts/life/LeadershipSchema.gd").valid(data.leadership): errors.append("Liderlik kaydı geçersiz.")
	if data.has("consequences") and not preload("res://scripts/life/ConsequencesSchema.gd").valid(data.consequences): errors.append("Gecikmiş sonuç kaydı geçersiz.")
	if data.has("doctrine") and not preload("res://scripts/life/DoctrineSchema.gd").valid(data.doctrine): errors.append("Öğreti kaydı geçersiz.")
	if data.has("dialogue") and not preload("res://scripts/life/DialogueSchema.gd").valid_state(data.dialogue): errors.append("Diyalog kaydı geçersiz.")
	if data.has("village_chapter") and not preload("res://scripts/life/VillageChapterSchema.gd").valid(data.village_chapter):
		errors.append("Köylü hikâyeleri kaydı geçersiz.")
	if data.has("story_v2") and not preload("res://scripts/life/LivingNarrativeSchema.gd").valid(data.story_v2): errors.append("Yaşayan hikâye V2 kaydı geçersiz.")
	for field in ["deaths","powers","cooldowns"]:
		if not data.get(field) is Dictionary: errors.append("living."+field+" nesne gerekli")
	if not errors.is_empty(): return errors
	if data.has("activity") and not data.activity is Dictionary:
		errors.append("İş kaydı nesne olmalı")
	elif data.has("activity") and not data.activity.is_empty():
		var job = data.activity
		if not job is Dictionary:
			errors.append("İş kaydı geçersiz")
		else:
			if job.get("kind") not in ["finish_book","copy_book","stand","council","debate","rival_peace"] or not job.get("payload") is Dictionary or job.get("region") not in ["karakuyu","sile"]: errors.append("İş tanımı geçersiz")
			if job.has("collect") and not job.collect is bool: errors.append("Stand işi geçersiz")
			for field in ["home","target"]:
				if not job.get(field) is String: errors.append("İş konumu geçersiz")
			for field in ["remaining","x","y"]:
				var value = job.get(field)
				if not (value is int or value is float) or not is_finite(float(value)) or value<0 or value>100000: errors.append("İş zamanı / konumu geçersiz")
			for field in ["actor_x","actor_y"]:
				if not job.has(field): continue
				var value = job[field]
				if not (value is int or value is float) or not is_finite(float(value)) or value<0 or value>1280: errors.append("İç mekân iş konumu geçersiz")
			if job.get("payload") is Dictionary:
				var payload: Dictionary = job.payload
				if job.get("kind")=="finish_book":
					if not payload.get("title") is String or not payload.get("pages") is Array: errors.append("Kitap işi geçersiz")
					else:
						if payload.pages.size()>100: errors.append("Çok fazla sayfa")
						for passage in payload.pages:
							if not passage is String or passage.length()>7000: errors.append("Kitap sayfası geçersiz")
				if job.get("kind") in ["copy_book","stand"] and not integer(payload.get("book_id"),0): errors.append("Kitap kimliği geçersiz")
				if job.get("kind")=="copy_book" and not integer(payload.get("amount"),1,100): errors.append("Kopya adedi geçersiz")
	if data.has("faith"):
		var faith = data.faith
		if not faith is Dictionary or not faith.get("name") is String or faith.name.length()>60 or faith.get("doctrine") not in ["aid","knowledge","tradition"]: errors.append("Öğreti kaydı geçersiz")
	if data.has("journey"):
		var journey = data.journey
		if not journey is Dictionary: errors.append("Yolculuk kaydı geçersiz")
		else:
			if not journey.get("active") is bool or journey.get("origin") not in ["karakuyu","sile"] or not journey.get("visited") is Array: errors.append("Yolculuk alanları geçersiz")
			else:
				for place in journey.visited:
					if place not in ["forest","camp","ridge"]: errors.append("Keşif noktası geçersiz")
			for coordinate in ["x","y","walked"]:
				var value = journey.get(coordinate,0)
				if not (value is int or value is float): errors.append("Yolculuk konumu geçersiz")
				elif not is_finite(float(value)) or value<0 or value>(3600 if coordinate=="x" else (1800 if coordinate=="y" else 100)): errors.append("Yolculuk sınırı geçersiz")
	if data.has("stories"):
		if not data.stories is Dictionary or data.stories.size()>256: errors.append("Görev günlüğü geçersiz")
		else:
			for quest in data.stories.values():
				if not quest is Dictionary:
					errors.append("Görev nesnesi geçersiz")
					continue
				if not quest.get("giver") is String or quest.get("kind") not in ["aid","heal","hauling","prayer","mediate"] or quest.get("region") not in ["karakuyu","sile"] or quest.get("status") not in ["active","completed","expired"] or not integer(quest.get("progress"),0,1) or not (quest.get("due") is int or quest.get("due") is float):
					errors.append("Görev alanları geçersiz")
				elif not is_finite(float(quest.due)) or float(quest.due)<0: errors.append("Görev süresi geçersiz")
	if data.has("officials"):
		if not data.officials is Dictionary: errors.append("Muhtarlık kaydı nesne olmalı")
		else:
			for uid in data.officials.values():
				if not uid is String or uid.is_empty(): errors.append("Muhtar UID geçersiz")
	if data.has("zones"):
		if not data.zones is Dictionary: errors.append("Bölge stoğu nesne olmalı")
		else:
			for zone in data.zones.values():
				if not zone is Dictionary or not integer(zone.get("day")) or not integer(zone.get("stock"),0,10000): errors.append("Bölge stoğu geçersiz")
	if data.has("hauling"):
		if not data.hauling is Dictionary: errors.append("Taşıma kaydı nesne olmalı")
		else:
			for job in data.hauling.values():
				if not job is Dictionary:
					errors.append("Taşıma işi geçersiz")
					continue
				for field in ["source","destination","item","region"]:
					if not job.get(field) is String: errors.append("Taşıma "+field+" gerekli")
				if job.get("stage") not in ["pickup","deliver"] or not integer(job.get("quantity"),1,100) or not integer(job.get("cargo"),0,100) or not integer(job.get("started")): errors.append("Taşıma aşaması geçersiz")
				elif (job.stage=="pickup" and job.cargo!=0) or (job.stage=="deliver" and job.cargo!=job.quantity): errors.append("Taşıma yükü tutarsız")
	if data.has("estates"):
		if not data.estates is Dictionary: errors.append("Miras kaydı geçersiz")
		else:
			for estate in data.estates.values():
				if not estate is Dictionary or not integer(estate.get("coins")) or not estate.get("heirs") is Array or not estate.get("unclaimed") is bool: errors.append("Miras alanları geçersiz")
	for kind in ["cinni","ilahi"]:
		if not integer(data.powers.get(kind),0,100): errors.append("living güç aralığı geçersiz")
	for key in data.cooldowns:
		var until = data.cooldowns[key]
		if not (until is int or until is float) or not is_finite(float(until)) or until<0: errors.append("living bekleme süresi geçersiz")
	for uid in data.deaths:
		var death = data.deaths[uid]
		if not death is Dictionary:
			errors.append("ölüm kaydı nesne gerekli")
			continue
		for field in ["uid","name","region","cause","household"]:
			if not death.get(field) is String: errors.append("ölüm."+field+" gerekli")
		if death.get("uid")!=uid or death.get("region") not in ["karakuyu","sile"]: errors.append("ölüm kimliği/köyü geçersiz")
		for field in ["at","burial_at","slot"]:
			if not integer(death.get(field)): errors.append("ölüm."+field+" geçersiz")
		if not death.get("buried") is bool: errors.append("defin bilgisi geçersiz")
		if not preload("res://scripts/life/FuneralRules.gd").valid_record(death): errors.append("cenaze aşaması geçersiz")
		if death.has("ceremony_window") and not integer(death.ceremony_window,15,60): errors.append("cenaze süresi geçersiz")
		for coordinate in ["grave_x","grave_y"]:
			if death.has(coordinate) and not integer(death[coordinate],0,100000): errors.append("mezar koordinatı geçersiz")
		if death.has("funeral_attendees"):
			if not death.funeral_attendees is Array: errors.append("cenaze katılımı geçersiz")
			else:
				for attendee in death.funeral_attendees:
					if not attendee is String: errors.append("cenaze katılımcı kimliği geçersiz")
	return errors
