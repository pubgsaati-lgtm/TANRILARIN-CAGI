extends RefCounted
const CHECK = preload("res://scripts/life/LifeCatalog.gd")
const TIME = preload("res://scripts/life/CommunitySaveSchema.gd")

static func validate(data: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	for region in data.resource_economy:
		var depot = data.resource_economy[region]
		if region not in ["karakuyu","sile"] or not depot is Dictionary or not CHECK.integer(depot.get("day"),-1) or not depot.get("stock") is Dictionary:
			errors.append("Kaynak deposu geçersiz")
			continue
		for amount in depot.stock.values():
			if not CHECK.integer(amount,0,80): errors.append("Kaynak stoğu geçersiz")
	for property in data.properties.values():
		if not property is Dictionary: continue
		if property.has("for_rent") and not property.for_rent is bool: errors.append("Kira izni geçersiz")
		if property.has("construction"):
			var job = property.construction
			if not job is Dictionary: errors.append("Şantiye geçersiz")
			else:
				for field in ["wood","stone","escrow","stage"]:
					if not CHECK.integer(job.get(field),0,100): errors.append("Şantiye "+field+" geçersiz")
				# -2 is reserved for a *tracked immigrant-owned* construction site.
				# Preserve earlier saves (-1 player / 0..31 NPC), but reject rogue -2.
				var visitor_site: bool = job.get("owner") == -2 and job.get("visitor_id") is String and not str(job.get("visitor_id","")).is_empty() and str(property.get("auto_house_for_visitor",property.get("builder_visitor","")))==str(job.visitor_id)
				if not CHECK.integer(job.get("stage"),0,4) or (not CHECK.integer(job.get("owner"),-1,31) and not visitor_site) or not TIME.time(job.get("next")) or not job.get("status") is String: errors.append("Şantiye aşaması geçersiz")
		if property.has("lease"):
			var lease = property.lease
			if not lease is Dictionary or not CHECK.integer(lease.get("tenant"),0,31) or not CHECK.integer(lease.get("amount"),1,1000) or not CHECK.integer(lease.get("arrears")) or not TIME.time(lease.get("next")): errors.append("Kira kaydı geçersiz")
		if property.has("speakers"):
			if not property.speakers is Array: errors.append("Hoparlör listesi geçersiz")
			else:
				for speaker in property.speakers:
					if not speaker is Dictionary or speaker.get("slot") not in ["door","courtyard","street"] or not TIME.time(speaker.get("x")) or not TIME.time(speaker.get("y")): errors.append("Hoparlör konumu geçersiz")
	for meeting in data.meetings.values():
		if not meeting is Dictionary or not meeting.has("weekdays"): continue
		if not meeting.weekdays is Array or meeting.weekdays.is_empty(): errors.append("Tekrar günleri geçersiz")
		else:
			for day in meeting.weekdays:
				if not CHECK.integer(day,0,6): errors.append("Hafta günü geçersiz")
	if data.community.has("groups"):
		if not data.community.groups is Dictionary: errors.append("Topluluk listesi geçersiz")
		else:
			for group in data.community.groups.values():
				if not group is Dictionary or group.get("region") not in ["karakuyu","sile"] or not group.get("name") is String or not group.get("members") is Array or not TIME.time(group.get("created")): errors.append("Topluluk geçersiz")
	return errors
