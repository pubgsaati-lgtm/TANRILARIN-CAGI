extends RefCounted

const CATALOG = preload("res://scripts/life/LifeCatalog.gd")

static func uniform(value: Variant) -> bool:
	return value is Dictionary and value.get("style") in ["robe","robe_trousers"] and value.get("primary") in ["bordeaux","green","blue","black","cream","gold"] and value.get("secondary") in ["bordeaux","green","blue","black","cream","gold"] and value.get("emblem") in ["star","circle","sun"] and value.get("headwear","none") in ["none","cap","hood"]

static func time(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value >= 0

static func validate(data: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	var community: Dictionary = data.community
	errors.append_array(preload("res://scripts/life/LodgeHabitsSchema.gd").validate(community))
	errors.append_array(preload("res://scripts/life/LodgeSaveSchema.gd").validate(community))
	if not community.is_empty():
		if not uniform(community.get("uniform")): errors.append("Kıyafet kaydı geçersiz")
		if community.get("garments") is Array:
			for garment in community.garments:
				if not uniform(garment): errors.append("Üretilmiş kıyafet geçersiz")
		if community.get("equipment") is Dictionary:
			for equipment in community.equipment.values():
				if not equipment is Dictionary: errors.append("Ekipman kaydı geçersiz")
				else:
					for installed in equipment.values():
						if not installed is bool: errors.append("Ekipman durumu geçersiz")
		if community.get("broadcast") is Dictionary and not community.broadcast.is_empty():
			if not time(community.broadcast.get("until")) or not community.broadcast.get("meeting") is String or not community.broadcast.get("text") is String or not community.broadcast.get("venue") is String: errors.append("Yayın kaydı geçersiz")
		var settings = community.get("settings")
		if settings is Dictionary and (settings.get("mode") not in ["normal","megaphone","speaker"] or not CATALOG.integer(settings.get("volume"),0,100)): errors.append("Ses ayarı geçersiz")
		if community.get("production") is Dictionary and not community.production.is_empty() and not uniform(community.production.get("uniform")): errors.append("Üretim kıyafeti geçersiz")
		if community.get("complaints") is Array:
			for complaint in community.complaints:
				if not complaint is Dictionary or complaint.get("region") not in ["karakuyu","sile"] or not CATALOG.integer(complaint.get("npc"),0,31) or not complaint.get("resolved") is bool or not complaint.get("text") is String: errors.append("Şikâyet kaydı geçersiz")
		if community.get("rumors") is Array:
			for rumor in community.rumors:
				if not rumor is Dictionary or not time(rumor.get("due")) or not rumor.get("id") is String or not rumor.get("text") is String or rumor.get("region") not in ["karakuyu","sile"]: errors.append("Söylenti kaydı geçersiz")
		if community.has("conversation"):
			var chat = community.conversation
			if not chat is Dictionary: errors.append("Sohbet kaydı geçersiz")
			else:
				if not chat.get("active") is bool or not chat.get("venue") is String or not chat.get("topic") is String or not chat.get("book") is String: errors.append("Sohbet başlığı geçersiz")
				for field in ["asked","pending","resolved"]:
					if not chat.get(field,{}) is Dictionary: errors.append("Sohbet durum kaydı geçersiz")
				if not chat.get("log") is Array or chat.get("log",[]).size()>80: errors.append("Sohbet geçmişi geçersiz")
				else:
					for line in chat.log:
						if not line is Dictionary or not line.get("who") is String or not line.get("text") is String: errors.append("Sohbet satırı geçersiz")
				for field in ["arrived","departures"]:
					if not chat.get(field,{}) is Dictionary: errors.append("Sohbet ziyaretçisi geçersiz")
				for field in ["joined","left","recalled"]:
					if not chat.get(field,[]) is Array: errors.append("Sohbet katılım listesi geçersiz")
				for field in ["events","last_summary"]:
					if not chat.get(field,[]) is Array or chat.get(field,[]).size()>100: errors.append("Sohbet özeti geçersiz")
					else:
						for event in chat.get(field,[]):
							if not event is Dictionary or not event.get("kind") is String or not event.get("text") is String or not time(event.get("at")): errors.append("Sohbet olayı geçersiz")
				if not CATALOG.integer(chat.get("page",0),0,100000) or not time(chat.get("last_spoke",0)): errors.append("Sohbet sayfa/zaman geçersiz")
				if not chat.get("present") is Array or not CATALOG.integer(chat.get("serial",0),0,1000000): errors.append("Sohbet katılım kaydı geçersiz")
		if community.has("conversation_care"):
			var care = community.conversation_care
			if not care is Dictionary or not CATALOG.integer(care.get("serial"),0,100000000) or not care.get("promises") is Array: errors.append("Yardım sözleri geçersiz")
			else:
				if care.promises.size()>128: errors.append("Yardım sözü sınırı aşıldı")
				var ids: Array = []
				for job in care.promises:
					if not job is Dictionary: errors.append("Yardım sözü geçersiz"); continue
					if not job.get("id") is String or job.get("id") in ids or not job.get("uid") is String or not job.get("region") is String or not CATALOG.integer(job.get("npc"),0,100000): errors.append("Yardım sözü kişisi geçersiz")
					ids.append(job.get("id"))
					if not CATALOG.integer(job.get("amount",1),1,10000) or not CATALOG.integer(job.get("delivered",0),0,int(job.get("amount",1))): errors.append("Yardım sözü miktarı geçersiz")
					if job.get("kind") not in ["food","health","money"] or job.get("status") not in ["pending","fulfilled","broken","closed"] or not time(job.get("created")) or not time(job.get("due")): errors.append("Yardım sözü süresi geçersiz")
				var people=care.get("people",{})
				if not people is Dictionary or people.size()>256: errors.append("Yardım geçmişi geçersiz")
				else:
					for uid in people:
						var entry=people[uid]
						if not uid is String or not entry is Dictionary: errors.append("Yardım kişisi geçersiz"); continue
						if not CATALOG.integer(entry.get("funds"),0,100000) or not entry.get("outcome") is String or not time(entry.get("at")): errors.append("Yardım sonucu geçersiz")
						if not entry.get("revealed") is Array or entry.get("revealed",[]).size()>3: errors.append("İhtiyaç bilgisi geçersiz")
						else:
							for kind in entry.revealed:
								if kind not in ["money","food","health"]: errors.append("İhtiyaç türü geçersiz")
	for meeting in data.meetings.values():
		if not meeting is Dictionary or not meeting.get("custom",false): continue
		for field in ["decisions","positions"]:
			if not meeting.get(field) is Dictionary: errors.append("Toplantı "+field+" geçersiz")
		for field in ["repeat","leader_present","rewarded"]:
			if not meeting.get(field) is bool: errors.append("Toplantı "+field+" geçersiz")
		for field in ["presence_checked_at","leader_minutes"]:
			if meeting.has(field) and not time(meeting[field]): errors.append("Toplantı "+field+" geçersiz")
		if meeting.has("leader_here") and not meeting.leader_here is bool: errors.append("Toplantı lider konumu geçersiz")
		if not meeting.get("venue") is String or meeting.get("kind") not in ["sohbet","vaaz","zikir","ayin"]: errors.append("Toplantı mekân/tür geçersiz")
		if meeting.get("positions") is Dictionary:
			for seat in meeting.positions.values():
				if not seat is Dictionary or not time(seat.get("x")) or not time(seat.get("y")) or not seat.get("seated") is bool: errors.append("Oturma kaydı geçersiz")
	for business in data.businesses.values():
		if not business is Dictionary or not business.get("definition") is Dictionary: continue
		if business.has("staff_capacity") and not CATALOG.integer(business.staff_capacity,0,12): errors.append("Çalışan kapasitesi geçersiz")
		var definition: Dictionary = business.definition
		if not definition.get("id") is String or definition.get("kind") != "shop" or definition.get("region") != business.get("region") or not definition.get("name") is String: errors.append("Dükkân tanımı geçersiz")
		if not time(definition.get("x")) or not time(definition.get("y")) or not definition.get("goods") is Dictionary: errors.append("Dükkân ürün/konum geçersiz")
		if definition.get("goods") is Dictionary:
			for goods in definition.goods.values():
				if not goods is Dictionary or not CATALOG.integer(goods.get("buy"),1,10000) or not CATALOG.integer(goods.get("sell"),0,10000) or not CATALOG.integer(goods.get("stock"),1,1000): errors.append("Dükkân fiyat/stok geçersiz")
	if data.population.get("visitors") is Dictionary:
		for visitor in data.population.visitors.values():
			if not visitor is Dictionary or not visitor.get("name") is String or not visitor.get("job") is String or visitor.get("region") not in ["karakuyu","sile"] or visitor.get("status") not in ["visiting","settled","departed"] or not time(visitor.get("expires")) or not CATALOG.integer(visitor.get("money")): errors.append("Ziyaretçi geçersiz")
	return errors
