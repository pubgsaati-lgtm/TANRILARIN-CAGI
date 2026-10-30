extends "res://scripts/life/LifeService.gd"

func install(position: String) -> Dictionary:
	if position not in ["door","courtyard","street"] or not game.inside_home or not life.properties.can_enter(life.home_id) or not life.community.installed("microphone"): return result(false,"Kendi evinde mikrofon ve geçerli hoparlör yeri gerekli.")
	var property: Dictionary = state.data.properties[life.home_id]
	if not property.has("speakers"): property.speakers = []
	for speaker in property.speakers:
		if speaker.slot == position: return result(false,"Bu konumda hoparlör var.")
	if game.coins<20: return result(false,"Hoparlör 20 altın.")
	game.coins -= 20
	var offset: Vector2 = {"door":Vector2.ZERO,"courtyard":Vector2(120,80),"street":Vector2(-120,100)}[position]
	property.speakers.append({"slot":position,"x":float(property.x)+offset.x,"y":float(property.y)+offset.y})
	life.refresh_markers()
	return result(true,"Hoparlör aynı mekânın amfisine bağlandı.")

func hears(person, property: Dictionary, mode: String, volume: int) -> bool:
	if volume <= 0 or person==null: return false
	if game.inside_home and property==state.data.properties.get(life.home_id,{}):
		if not life.broadcast_equipment.audible(mode): return false
		var key := str(int(person.data.id))
		if game.v07_home.guest_positions.has(key):
			return life.broadcast_equipment.indoor_source(mode).distance_to(game.v07_home.guest_positions[key])<=life.broadcast_equipment.indoor_radius(mode,volume)
	var radius := (80.0 if mode == "normal" else (350.0 if mode == "megaphone" else 750.0))*volume/100.0
	var sources: Array = [point(property)]
	if mode == "speaker":
		for speaker in property.get("speakers",[]): sources.append(point(speaker))
	for source in sources:
		var reach: float = radius*(0.55 if person.data.get("inside",false) else 1.0)
		for other in state.data.properties.values():
			if other == property or other.region != property.region or not other.built: continue
			var center := point(other)-Vector2(0,25)
			if Geometry2D.get_closest_point_to_segment(center,source,person.position).distance_to(center)<35: reach *= 0.8
		if source.distance_to(person.position)<=reach: return true
	return false

func update_meeting(identifier: String, venue: String, starts: float) -> Dictionary:
	var meeting: Dictionary = state.data.meetings.get(identifier,{})
	if not meeting.get("custom",false) or meeting.status != "scheduled" or starts <= state.now() or not life.gatherings.venue_valid(venue): return result(false,"Planlı toplantı, gelecek saat ve uygun mekân gerekli.")
	var available: Dictionary = life.messages.availability(meeting.region,starts,float(meeting.get("duration",120)),identifier,meeting.has("worship"))
	if not available.ok: return available
	meeting.venue = venue
	meeting.starts_at = starts
	meeting.notified_ids.clear()
	meeting.decisions.clear()
	state.data.messages.erase(identifier)
	return result(true,"Yer/saat değişti; eski duyuru geçersiz, yeniden duyurmalısın.")

func weekdays(identifier: String, days: Array) -> Dictionary:
	var meeting: Dictionary = state.data.meetings.get(identifier,{})
	if meeting.get("status","") != "scheduled" or not meeting.get("custom",false) or days.is_empty(): return result(false,"Planlı toplantı ve en az bir gün seç.")
	for day in days:
		if not catalog.integer(day,0,6): return result(false,"Haftanın günleri 0–6 olmalı.")
	meeting.weekdays = days.duplicate()
	meeting.repeat = true
	return result(true,"Tekrar günleri kaydedildi; ilk toplantının saati değişmedi.")

func advance(now: float) -> void:
	var data: Dictionary = life.community.data()
	if data.broadcast.is_empty() or now >= float(data.broadcast.until) or data.settings.mode == "normal" or int(data.settings.volume)<60: return
	var due := float(data.broadcast.get("next_warning",float(data.broadcast.until)-45))
	if now<due: return
	data.broadcast.next_warning = due+15
	var property: Dictionary = state.data.properties.get(data.broadcast.venue,{})
	if property.is_empty(): return
	for person in game.villagers:
		if person.data.get("dead",false) or not hears(person,property,data.settings.mode,int(data.settings.volume)): continue
		if int(person.data.get("trust",50))>=60 and int(game.minute/60)<21: continue
		var count := int(person.data.get("noise_warnings",0))+1
		person.data.noise_warnings = count
		person.data.hostility = mini(100,int(person.data.get("hostility",0))+3)
		if count<=3:
			data.complaints.append({"region":state.data.region_id,"npc":int(person.data.id),"resolved":false,"text":"Yayın uzadı. "+("Muhtara şikâyet edeceğim!" if count==3 else "Lütfen sesi kıs."),"at":now})
			life.community.remember(person.data,"noise_duration_"+str(game.day)+"_"+str(count),"Uzun yayın beni rahatsız etti.",-1)
	if data.complaints.size()>80: data.complaints = data.complaints.slice(data.complaints.size()-80)
