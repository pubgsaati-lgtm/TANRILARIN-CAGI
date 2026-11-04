extends "res://scripts/life/LifeService.gd"

func zone_kind(meeting: Dictionary) -> String:
	return "worship" if meeting.has("worship") else "meeting"

func anchor(meeting: Dictionary) -> Vector2:
	return life.zones.square_bounds(meeting.region).get_center()

func venue_valid(venue: String) -> bool:
	if venue == "square": return true
	var property: Dictionary = state.data.properties.get(venue,{})
	return property.get("region") == state.data.region_id and property.get("built",false) and int(property.get("damage",0)) == 0 and (property.get("public_access",false) or -1 in property.get("owners",[]) or life.career.rewards.has_key(venue))

func schedule(clock: String, days: int, kind: String, venue: String, repeat: bool) -> Dictionary:
	if kind=="zikir" and not life.worship.worship_venue(venue,state.data.region_id): return result(false,"Zikir için dergâh veya ibadethane seç.")
	var parts := clock.split(":")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int(): return result(false,"Saat HH:MM biçiminde olmalı.")
	var hour := int(parts[0])
	var minute := int(parts[1])
	if hour < 0 or hour > 23 or minute < 0 or minute > 59 or days < 0 or days > 7 or kind not in ["sohbet","vaaz","zikir","ayin"] or not venue_valid(venue): return result(false,"Saat, tür veya mekân uygun değil.")
	var at: float = floorf(state.now()/1440)*1440+days*1440+hour*60+minute
	var outcome: Dictionary = life.messages.schedule(state.data.region_id,at)
	if not outcome.ok: return outcome
	game.meeting_built = true # Preserve old story progression through actual planning.
	game._advance_story("toplanti")
	var meeting: Dictionary = state.data.meetings[outcome.id]
	meeting.merge({"custom":true,"venue":venue,"kind":kind,"repeat":repeat,"decisions":{},"positions":{},"leader_present":false,"rewarded":false})
	outcome.reason = "%s · %s · %s. Vaazda duyur veya haberci gönder." % [kind,"Köy meydanı" if venue=="square" else str(state.data.properties.get(venue,{}).get("name","Toplantı yeri")),clock]
	return outcome

func announce(identifier: String, heard: Array) -> Dictionary:
	var meeting: Dictionary = state.data.meetings.get(identifier,{})
	if meeting.get("status") != "scheduled" or not meeting.get("custom",false): return result(false,"Duyurulacak toplantı yok.")
	if meeting.region!=state.data.region_id: return result(false,"Başka köye yüz yüze duyuru yapılamaz; haberci gönder.")
	var reached := 0
	for person_id in heard:
		var person = npc(int(person_id))
		if person==null or person.data.get("dead",false): continue
		if not meeting.notified_ids.has(int(person_id)):
			meeting.notified_ids.append(int(person_id))
			reached += 1
	if reached==0: return result(false,"Yeni dinleyici yok; aynı duyuru tekrar sayılmadı.")
	return result(true,"Duyuru %d yeni kişiye ulaştı." % reached)

func announce_audience(identifier: String) -> Dictionary:
	var heard: Array = []
	for person in game.audience: heard.append(int(person.data.id))
	if heard.is_empty():
		for person in game.villagers:
			if not person.data.get("dead",false) and person.visible and person.position.distance_to(game.player.position) < 140: heard.append(int(person.data.id))
	return announce(identifier,heard)

func broadcast(message: String, mode: String, volume: int) -> Dictionary:
	if game.inside_home and game.v07_home.current_floor>0: return result(false,"Sohbet ve vaaz için alt kattaki salona in.")
	if not game.inside_home or not venue_valid(life.home_id) or busy() or message.strip_edges().length() < 3 or message.length() > 450: return result(false,"İzinli bir iç mekânda 3–450 karakterlik konuşma yaz.")
	if mode not in ["normal","megaphone","speaker"] or volume < 0 or volume > 100: return result(false,"Yayın ayarı geçersiz.")
	if mode == "megaphone" and not life.community.installed("megaphone"): return result(false,"Megafon gerekiyor.")
	if mode == "speaker" and (not life.community.installed("microphone") or not life.community.installed("speaker")): return result(false,"Mikrofon ve kapı hoparlörü gerekiyor.")
	if not life.broadcast_equipment.audible(mode): return result(false,"Seçtiğin ses cihazı kapalı; önce aç.")
	if mode=="speaker" and not life.broadcast_equipment.microphone_near(): return result(false,"Mikrofona yaklaş veya Ses cihazları bölümünden yanına yerleştir.")
	var data: Dictionary = life.community.data()
	if not data.broadcast.is_empty() and float(data.broadcast.until) > state.now():
		if not life.conversation.data().active or data.broadcast.get("venue","")!=life.home_id: return result(false,"Mevcut yayını bitir veya kapat.")
		var existing: Dictionary = state.data.meetings.get(data.broadcast.get("meeting",""),{})
		if existing.is_empty(): return result(false,"Sohbet toplantısı bulunamadı; oturumu bitirip yeniden aç.")
		data.settings = {"mode":mode,"volume":volume}
		data.broadcast.text = message
		data.broadcast.until = state.now()+60
		var listeners: Array = []
		for person in game.villagers:
			if not person.data.get("dead",false) and life.broadcast_network.hears(person,state.data.properties[life.home_id],mode,volume):
				listeners.append(int(person.data.id))
				if int(person.data.id) not in life.conversation.data().left and not existing.notified_ids.has(int(person.data.id)): existing.notified_ids.append(int(person.data.id))
		life.calls.proclaim(message,listeners)
		life.voice.configure(mode,volume)
		life.voice.speak(message)
		return result(true,"Sohbet devam ediyor.")
	var outcome: Dictionary = life.messages.schedule(state.data.region_id,state.now()+1,60)
	if not outcome.ok: return outcome
	data.settings = {"mode":mode,"volume":volume}
	var property: Dictionary = state.data.properties[life.home_id]
	var heard: Array = []
	var serial := int(state.data.receipts.get("broadcast_serial",0))+1
	state.data.receipts.broadcast_serial = serial
	for person in game.villagers:
		if person.data.get("dead",false): continue
		if not life.broadcast_network.hears(person,property,mode,volume): continue
		heard.append(int(person.data.id))
		var quiet_hours: bool = int(game.minute/60) >= 21 or int(game.minute/60) < 7
		if mode != "normal" and volume >= 60 and (quiet_hours or int(person.data.get("trust",50)) < 30):
			data.complaints.append({"region":state.data.region_id,"npc":int(person.data.id),"resolved":false,"text":"Sesi kıs; dinlenmek istiyorum!","at":state.now()})
			life.community.remember(person.data,"noise_"+str(serial),"Yayın yüzünden rahatsız oldum.",-2)
			person.say("Sesi biraz kıs!",5)
			if not life.operations.reserved(str(person.data.get("uid",""))) and person.move_mode not in ["attack","flee","down"]: person.go_to(point(property)+Vector2(0,55),"life_complaint")
	var meeting: Dictionary = state.data.meetings[outcome.id]
	meeting.merge({"custom":true,"venue":life.home_id,"kind":"vaaz","repeat":false,"decisions":{},"positions":{},"leader_present":true,"rewarded":false})
	meeting.notified_ids = heard
	life.calls.proclaim(message,heard)
	data.broadcast = {"until":state.now()+60,"meeting":outcome.id,"text":message,"venue":life.home_id}
	life.player_action.play("sermon",8)
	life.voice.configure(mode,volume)
	if not life.voice.speak(message) and game.voice_enabled: game._toast("Efektli ses için Windows masaüstü ve kurulu sistem sesi gerekli.")
	return result(true,"Yayın başladı; %d kişi duydu. Dinlemek kendi kararları." % heard.size())

func active() -> bool:
	var data: Dictionary = life.community.data()
	if not data.broadcast.is_empty() and float(data.broadcast.until) > state.now(): return true
	for meeting in state.data.meetings.values():
		if meeting.get("custom",false) and meeting.status in ["scheduled","gathering"]: return true
		if meeting.has("worship") and meeting.get("status","")=="finished" and not meeting.get("exiting_ids",[]).is_empty() and game.inside_home and life.home_id==str(meeting.get("venue","")): return true
	return false

func reserved(identifier: int) -> bool:
	if life.personal_prayer.npc_reserved(identifier): return true
	var walker = npc(identifier)
	if walker!=null and walker.move_mode=="worship_to_meeting": return true
	for meeting in state.data.meetings.values():
		if meeting.has("worship") and meeting.get("status","")=="finished" and meeting.region==state.data.region_id and meeting.get("exiting_ids",[]).has(identifier): return true
		if meeting.get("custom",false) and meeting.region == state.data.region_id and meeting.notified_ids.has(identifier) and (meeting.status=="gathering" or meeting.has("worship") and meeting.status=="scheduled" and state.now()>=float(meeting.starts_at)-float(life.worship.config.get("travel_lead_minutes",40)) and state.now()<float(meeting.starts_at)) and meeting.decisions.get(str(identifier),"Katılıyorum.")=="Katılıyorum.": return true
	return false

# Worship uses the E hotspot, rather than a fabricated building center.
func worship_door(meeting: Dictionary) -> Vector2:
	var property: Dictionary = state.data.properties.get(str(meeting.get("venue","")),{})
	var at: Vector2 = point(property)
	if str(meeting.get("venue",""))=="square": return anchor(meeting)
	if str(meeting.get("region",""))!=str(state.data.region_id): return at
	for hotspot in game.world.get_meta("toolkit_doors",[]):
		if str(hotspot.get("id",""))==str(meeting.get("venue","")): return hotspot.position
	return at

# The authored E marker can be a few pixels inside a solid building foot.
# Approach its closest navigable cell while still requiring physical proximity.
func worship_entry_approach(door: Vector2) -> Vector2:
	if game.world.nav_grid==null: return door
	for offset in [Vector2.ZERO,Vector2(0,14),Vector2(-14,8),Vector2(14,8),Vector2(0,-14),Vector2(0,32),Vector2(-32,0),Vector2(32,0),Vector2(0,-32),Vector2(0,48)]:
		var option: Vector2 = door+offset
		var cell := Vector2i(int(option.x/32.0),int(option.y/32.0))
		if game.world.nav_grid.is_in_boundsv(cell) and not game.world.nav_grid.is_point_solid(cell):
			return option
	return door

func worship_entry_reached(position: Vector2, door: Vector2) -> bool:
	var approach: Vector2 = worship_entry_approach(door)
	return position.distance_to(approach)<=10.0 and position.distance_to(door)<=58.0

func worship_queue_spot(door: Vector2, order: int) -> Vector2:
	var column: int = posmod(order,5)
	var row: int = int(order/5)
	return door+Vector2((float(column)-2.0)*46.0,82.0+float(row)*48.0)

func worship_safe_spot(desired: Vector2, fallback: Vector2) -> Vector2:
	if game.world.nav_grid==null: return fallback
	var cell := Vector2i(int(desired.x/32.0),int(desired.y/32.0))
	if not game.world.nav_grid.is_in_boundsv(cell) or game.world.nav_grid.is_point_solid(cell): return fallback
	return desired

# Room travel to ENTRY precedes exit. Outside, walkers emerge through the E door in order.
# After the E threshold, each worshipper walks to an individual meeting-zone
# slot. Only on arrival do they continue to their own work or home.
func worship_meeting_destination(region: String, ordinal: int) -> Vector2:
	var area: Rect2 = life.zones.bounds(region,"meeting")
	var midpoint: Vector2 = area.get_center()
	if area.size.x<96 or area.size.y<96: return midpoint
	for attempt in range(15):
		var index: int = posmod(ordinal+attempt,15)
		var spot: Vector2 = midpoint+Vector2((float(index%5)-2.0)*32.0,(float(int(index/5))-1.0)*36.0)
		var cell: Vector2i = Vector2i(int(spot.x/32.0),int(spot.y/32.0))
		if game.world.nav_grid!=null and game.world.nav_grid.is_in_boundsv(cell) and not game.world.nav_grid.is_point_solid(cell):
			return spot
	return midpoint

func worship_send_to_meeting(person, region: String, ordinal: int) -> void:
	var hour: int = int(fposmod(state.now(),1440.0)/60.0)
	var employed: bool = str(person.data.get("employment","employed"))=="employed"
	var to_work: bool = hour>=8 and hour<17 and employed
	var home: Vector2 = Vector2(float(person.data.get("home_x",person.position.x)),float(person.data.get("home_y",person.position.y)))
	var work: Vector2 = Vector2(float(person.data.get("work_x",home.x)),float(person.data.get("work_y",home.y)))
	person.data.worship_final_x = work.x if to_work else home.x
	person.data.worship_final_y = work.y if to_work else home.y
	person.data.worship_final_mode = "work" if to_work else "home"
	person.data.worship_cooldown_until = state.now()+10.0
	person.go_to(worship_meeting_destination(region,ordinal),"worship_to_meeting")

func complete_worship_exit(identifier: int) -> bool:
	for meeting in state.data.meetings.values():
		if not meeting is Dictionary or not meeting.has("worship") or meeting.get("status","")!="finished": continue
		var leaving: Array = meeting.get("exiting_ids",[])
		if not leaving.has(identifier) or str(meeting.get("region",""))!=str(state.data.region_id): continue
		if state.now()<float(meeting.get("next_exit_at",0.0)): return false
		var actor = npc(identifier)
		if actor == null: return false
		var doorway: Vector2 = worship_door(meeting)
		var ordinal: int = int(meeting.get("departed_count",0))
		# The physical E threshold is single-file. A previously emerged actor
		# must clear it before the next citizen can appear outside.
		var occupied: bool = false
		for other in game.villagers:
			if other==actor or not other.visible or other.data.get("dead",false): continue
			if other.position.distance_to(doorway)<32.0:
				occupied = true
				break
		if occupied:
			if not meeting.has("blocked_exit_since"): meeting.blocked_exit_since = state.now()
			if state.now()-float(meeting.blocked_exit_since)<8.0: return false
		meeting.erase("blocked_exit_since")
		actor.position = doorway+Vector2(-24.0 if occupied and ordinal%2==0 else (24.0 if occupied else 0.0),24.0 if occupied else 0.0)
		actor.data.erase("gathering_venue")
		actor.data.erase("worship_departing")
		actor.visible = not actor.data.get("dead",false)
		worship_send_to_meeting(actor,str(meeting.region),ordinal)
		leaving.erase(identifier)
		meeting.exiting_ids = leaving
		meeting.departed_count = ordinal+1
		meeting.next_exit_at = state.now()+2.0
		return true
	return false

func slots(meeting: Dictionary) -> Array:
	var positions: Array = []
	if meeting.venue=="square":
		var area: Rect2 = life.zones.square_bounds(meeting.region)
		var limit: int = 40
		for row in range(maxi(1,int(area.size.y/35)-1)):
			for column in range(maxi(1,int(area.size.x/30))):
				if positions.size()>=limit: return positions
				var location := area.position+Vector2(15+column*30,45+row*35)
				positions.append({"x":location.x,"y":location.y,"seated":false})
		return positions
	if meeting.has("worship"):
		var limit: int = mini(18,int(state.data.properties.get(meeting.venue,{}).get("capacity",18)))
		var local_room: bool = game.inside_home and game.v07_home.current_floor==0 and life.home_id==meeting.venue
		if local_room:
			var sit_spots: Dictionary = game.v07_home.seats.available()
			for identifier in sit_spots:
				if identifier == game.v07_home.seats.player_seat: continue
				var slot: Dictionary = sit_spots[identifier].duplicate(true)
				slot.seat_id = identifier
				slot.seated = true
				positions.append(slot)
				if positions.size()>=limit: return positions
		for row in range(3):
			for column in range(6):
				if positions.size()>=limit: return positions
				var location := Vector2(390+column*100,340+row*65)
				if local_room:
					if not game.v07_home.walkable(location): continue
					if positions.any(func(slot): return Vector2(slot.x,slot.y).distance_to(location)<42): continue
				positions.append({"x":location.x,"y":location.y,"seated":false})
		return positions
	var capacity := 12
	if meeting.venue != "square":
		var property: Dictionary = state.data.properties.get(meeting.venue,{})
		capacity = int(property.get("capacity",12))
	if capacity <= 0: return positions
	var local_room: bool = game.inside_home and game.v07_home.current_floor==0 and life.home_id == meeting.venue
	if local_room:
		var seats: Dictionary = game.v07_home.seats.available()
		for identifier in seats:
			if identifier == game.v07_home.seats.player_seat: continue
			var slot: Dictionary = seats[identifier].duplicate()
			slot.seat_id = identifier
			slot.seated = true
			positions.append(slot)
			if positions.size() >= capacity: return positions
	for row in range(5):
		for column in range(8):
			var location := Vector2(270+column*100,300+row*48)
			if absf(location.x-640)<65: continue
			if local_room:
				if not game.v07_home.walkable(location) or game.v07_home.guest_route(game.v07_home.ENTRY,location).is_empty(): continue
				if positions.any(func(slot): return Vector2(slot.x,slot.y).distance_to(location)<45): continue
			positions.append({"x":location.x,"y":location.y,"seated":false})
			if positions.size() >= capacity: return positions
	return positions

func attendance_reason(record: Dictionary, meeting: Dictionary) -> String:
	if meeting.has("worship") and float(record.get("worship_cooldown_until",-1.0))>state.now(): return "Yeni ibadetten çıktım."
	if life.home_visitors.reserved(record): return "Kapı ziyaretini tamamlamalıyım."
	if record.get("dead",false): return "Yaşamıyor."
	var property: Dictionary = state.data.properties.get(meeting.get("venue",""),{})
	if property.has("secret_parent") and str(record.get("uid","")) not in property.get("secret_access",[]): return "Bu odaya erişim iznim yok."
	if life.personality.reluctant(record): return "Tutulmayan sözün ardından biraz mesafe istiyorum."
	if int(record.get("age",26))<15: return "Yaşım bu etkinlik için uygun değil."
	if meeting.has("worship") and not life.worship.eligible(record): return "Bu vakitte ibadet için uygun değilim."
	if life.escort.reserved(record): return "Şu anda refakat görevindeyim."
	if life.property_links.reserved(record): return "Depolar arasında malzeme taşıyorum."
	if meeting.venue=="square" and not life.zones.allowed(meeting.region,zone_kind(meeting),record): return "Bu alana erişimim yok."
	if int(record.get("attack_target",-1)) != -1: return "Çatışmadayım."
	if life.operations.reserved(str(record.get("uid",""))): return "Başka görevim var."
	var invited_for_health := false
	for entry in life.calls.queue:
		if int(entry.id)==int(record.id) and entry.need=="health": invited_for_health = true
	if life.requests.has_status(record,"illness") and not invited_for_health: return "Hastayım."
	var hour := int(float(meeting.starts_at)/60)%24
	if not meeting.has("worship") and record.get("employment","employed") == "employed" and hour >= 8 and hour < 17 and not record.get("follower",false): return "Çalışıyorum."
	var threshold := 35 if life.community.has_role("host",meeting.region) else 40
	threshold-=life.doctrine.site_bonus(str(meeting.region),str(meeting.venue))
	if not meeting.has("worship") and int(record.get("trust",0))+int(record.get("interest",0))/2 < threshold and not record.get("follower",false): return "İlgimi çekmiyor."
	return "Katılıyorum."

# A legacy thirty-person stress save can reference NPCs 10–29 in a
# scheduled/active prayer. Keep the old attendance snapshot, but drop their
# inactive IDs from LIVE queues so no ghost person blocks a seat or doorway.
func retire_archived_worship_ids(meeting: Dictionary) -> void:
	if not meeting.has("worship") or str(meeting.get("region",""))!=str(state.data.region_id): return
	if str(meeting.get("status",""))=="finished" and meeting.get("exiting_ids",[]).is_empty(): return
	var archived: Array = state.data.regions.get(str(meeting.region),{}).get("stress_test_archive",[])
	if archived.is_empty(): return
	var retired: Dictionary = {}
	for record in archived:
		if record is Dictionary: retired[str(int(record.get("id",-1)))] = true
	var backup: Dictionary = meeting.get("stress_guest_archive",{})
	for field in ["notified_ids","attendee_ids","exiting_ids"]:
		if not meeting.has(field): continue
		var previous: Array = meeting.get(field,[])
		var kept: Array = []
		for identifier in previous:
			if not retired.has(str(int(identifier))): kept.append(identifier)
		if kept.size()!=previous.size():
			if not backup.has(field): backup[field] = previous.duplicate(true)
			meeting[field] = kept
	for field in ["positions","decisions"]:
		var entries: Dictionary = meeting.get(field,{})
		for key in retired:
			if entries.has(key):
				if not backup.has(field): backup[field] = entries.duplicate(true)
				entries.erase(key)
	if retired.has(str(int(meeting.get("approaching_id",-1)))):
		meeting.approaching_id = -1
	if not backup.is_empty(): meeting.stress_guest_archive = backup

func advance(now: float) -> void:
	life.conversation.keep_alive(now)
	var additions: Array = []
	for identifier in state.data.meetings:
		var meeting: Dictionary = state.data.meetings[identifier]
		retire_archived_worship_ids(meeting)
		if meeting.has("worship") and meeting.get("status","")=="finished" and not meeting.get("exiting_ids",[]).is_empty():
			if meeting.region != state.data.region_id:
				# Unseen other regions simulate departure without moving on-screen actors.
				for person_id in meeting.exiting_ids:
					var profile: Dictionary = life.regions.profile(str(meeting.region),int(person_id))
					if not profile.is_empty(): profile.erase("gathering_venue")
				meeting.exiting_ids = []
				continue
			var first_id: int = int(meeting.exiting_ids[0])
			if life.regions.profile(str(meeting.region),first_id).get("dead",false) or npc(first_id)==null:
				var remaining: Array = meeting.exiting_ids
				remaining.pop_front()
				meeting.exiting_ids = remaining
				continue
			if not game.inside_home or life.home_id!=str(meeting.get("venue","")):
				complete_worship_exit(first_id)
			continue
		if not meeting.get("custom",false) or meeting.status == "finished": continue
		var property: Dictionary = state.data.properties.get(meeting.venue,{})
		if meeting.venue=="square" and not life.zones.allowed(meeting.region,zone_kind(meeting)):
			release(meeting)
			meeting.status = "finished"
			meeting.cancel_reason = "Özel alan kapatıldı."
			continue
		if meeting.venue != "square" and (property.is_empty() or int(property.get("damage",0)) > 0 or (not property.get("public_access",false) and -1 not in property.get("owners",[]) and not life.career.rewards.has_key(str(meeting.venue)))):
			release(meeting)
			meeting.status = "finished"
			meeting.cancel_reason = "Mekân kullanılamıyor; yeniden duyuru gerekli."
			continue
		var starts: float = float(meeting.starts_at)
		var early_window: float = float(life.worship.config.get("early_entry_minutes",30))
		var travel_window: float = float(life.worship.config.get("travel_lead_minutes",90))
		var early_worship: bool = meeting.has("worship") and meeting.venue!="square" and now>=starts-early_window
		if now < starts:
			# Walk towards distinct queue points within the configured travel window.
			# Once only 30 remain, guests enter through E without starting prayer.
			if meeting.has("worship") and now>=starts-travel_window and meeting.region==state.data.region_id:
				var doorway: Vector2 = worship_door(meeting)
				var queue_index: int = 0
				for person_id in meeting.notified_ids:
					var record: Dictionary = life.regions.profile(meeting.region,int(person_id))
					if record.is_empty() or meeting.attendee_ids.has(int(person_id)): continue
					var key: String = str(int(person_id))
					if not meeting.decisions.has(key): meeting.decisions[key] = attendance_reason(record,meeting)
					if meeting.decisions[key]!="Katılıyorum." or not life.worship.eligible(record): continue
					var actor = npc(int(person_id))
					if actor == null or actor.move_mode in ["attack","flee","defend","down","construction","life_call"]: continue
					var spot: Vector2 = worship_queue_spot(doorway,queue_index)
					queue_index += 1
					if now<starts-early_window:
						spot = worship_safe_spot(spot,spot+Vector2(0,32))
						actor.go_to(spot,"life_gathering")
			if not early_worship: continue
		else:
			meeting.status = "gathering"
		# Once the service starts, the doorway is closed to new worshippers.
		# Late citizens leave their queues and walk via the public meeting zone
		# towards their usual job/home. Already admitted worshippers remain inside.
		if meeting.has("worship") and now>=starts and not meeting.get("entry_closed",false):
			var late_index: int = 0
			for person_id in meeting.notified_ids:
				if meeting.attendee_ids.has(int(person_id)): continue
				var key: String = str(int(person_id))
				var actor = npc(int(person_id)) if meeting.region==state.data.region_id else null
				if actor!=null and actor.move_mode=="life_gathering":
					worship_send_to_meeting(actor,str(meeting.region),late_index+meeting.attendee_ids.size())
				late_index += 1
				meeting.decisions[key] = "İbadet başladı; geç kaldım."
			meeting.entry_closed = true
			meeting.approaching_id = -1
		var available := slots(meeting)
		var active_region: bool = meeting.region == state.data.region_id
		var entrance: Vector2 = worship_door(meeting) if meeting.has("worship") else (point(property) if meeting.venue != "square" else anchor(meeting))
		var present: bool = active_region and not life.sleeping.active and ((game.inside_home and game.v07_home.current_floor==0 and life.home_id == meeting.venue) or (meeting.venue == "square" and not game.inside_home and game.player.position.distance_to(entrance)<100))
		var end: float = float(meeting.starts_at)+float(meeting.get("duration",120))
		# Waiting inside is not prayer time and cannot count as leading worship.
		var checked_at: float = maxf(starts,minf(now,end)) if early_worship else minf(now,end)
		var previous_check: float = float(meeting.get("presence_checked_at",checked_at))
		if present and meeting.get("leader_here",false):
			meeting.leader_minutes = float(meeting.get("leader_minutes",0))+maxf(0,checked_at-previous_check)
		meeting.presence_checked_at = maxf(previous_check,checked_at)
		meeting.leader_here = present
		meeting.leader_present = float(meeting.get("leader_minutes",0)) >= float(meeting.get("duration",120))*0.5
		# Recover stale door ownership after a death, cancellation or save reload.
		if meeting.has("worship"):
			var doorway_owner: int = int(meeting.get("approaching_id",-1))
			if doorway_owner>=0:
				var owner_record: Dictionary = life.regions.profile(str(meeting.region),doorway_owner)
				if not meeting.notified_ids.has(doorway_owner) or meeting.attendee_ids.has(doorway_owner) or owner_record.is_empty() or owner_record.get("dead",false) or meeting.decisions.get(str(doorway_owner),"")!="Katılıyorum.":
					meeting.approaching_id = -1
		for person_id in meeting.notified_ids:
			# No last-second arrival can join an already completed 30-minute prayer.
			if meeting.has("worship") and now>=end: break
			var record: Dictionary = life.regions.profile(meeting.region,int(person_id))
			if record.is_empty(): continue
			var key := str(int(person_id))
			if not meeting.decisions.has(key): meeting.decisions[key] = attendance_reason(record,meeting)
			if meeting.decisions[key] != "Katılıyorum." or record.get("dead",false): continue
			if meeting.attendee_ids.has(int(person_id)):
				if active_region and meeting.venue != "square":
					var attendee = npc(int(person_id))
					attendee.data.gathering_venue = meeting.venue
					attendee.visible = false
				elif active_region:
					var attendee = npc(int(person_id))
					var seat: Dictionary = meeting.positions.get(key,{})
					if not seat.is_empty(): attendee.go_to(Vector2(seat.x,seat.y),"life_gathering")
					if meeting.has("worship") and not seat.is_empty() and attendee.position.distance_to(Vector2(seat.x,seat.y))<10:
						attendee.facing = 3
						if attendee.action_visual.action!="worship": attendee.action_visual.play("worship",2)
						else: attendee.action_visual.remaining = 2
				continue
			if available.size() <= meeting.attendee_ids.size():
				meeting.decisions[key] = "İçeride yer kalmadı."
				continue
			if active_region:
				var person = npc(int(person_id))
				if person == null or person.move_mode in ["attack","flee","defend","down"]: continue
				if meeting.has("worship") and meeting.venue!="square":
					# Citizens enter naturally at different lead times (28,19,11,7 min),
					# rather than all charging the threshold exactly 30 minutes early.
					var leads: Array[int] = [28,25,22,19,16]
					var lead: float = minf(early_window,float(leads[posmod(int(person_id)+int(floorf(starts/1440.0)),leads.size())]))
					if now<starts-lead: continue
					# Only one candidate owns the doorway at a time. Others hold
					# their distinct exterior queue spots until this person enters.
					if now<float(meeting.get("next_entry_at",starts-early_window)): continue
					var approaching: int = int(meeting.get("approaching_id",-1))
					if approaching==-1:
						meeting.approaching_id = int(person_id)
						meeting.approaching_since = now
						approaching = int(person_id)
					if approaching!=int(person_id): continue
					if now-float(meeting.get("approaching_since",now))>float(life.worship.config.get("door_timeout_minutes",12)):
						# A permanently blocked doorway cannot freeze the entire village.
						meeting.decisions[key] = "Kapı önü tıkalı; bu vakte yetişemedim."
						# Leave the single doorway clear so later citizens can try.
						var back: Vector2 = worship_safe_spot(worship_queue_spot(entrance,meeting.attendee_ids.size()+5),entrance+Vector2(0,128))
						person.go_to(back,"life_gathering")
						meeting.approaching_id = -1
						continue
					person.go_to(worship_entry_approach(entrance),"life_gathering")
					if not worship_entry_reached(person.position,entrance): continue
					meeting.next_entry_at = now+float(life.worship.config.get("entry_interval_minutes",4))
					meeting.approaching_id = -1
				else:
					person.go_to(entrance,"life_gathering")
					if person.position.distance_to(entrance)>60.0: continue
			meeting.positions[key] = available[meeting.attendee_ids.size()]
			meeting.attendee_ids.append(int(person_id))
			if active_region and meeting.venue != "square":
				var person = npc(int(person_id))
				person.data.gathering_venue = meeting.venue
				person.visible = false
		if now >= end:
			if not meeting.rewarded:
				meeting.rewarded = true
				# The scheduled prayer proceeds independently of the player's presence.
				# Never punish NPC worshippers for a missing player leader.
				if not meeting.has("worship"):
					life.doctrine.sacred(meeting,identifier)
					if meeting.leader_present and not meeting.attendee_ids.is_empty():
						life.leadership.event("meeting:"+str(identifier),"meeting")
						life.history.record("meeting:"+str(identifier),"Ortak toplantı",str(meeting.attendee_ids.size())+" katılımcıyla toplantı tamamlandı.","belief")
					for person_id in meeting.attendee_ids:
						var record: Dictionary = life.regions.profile(meeting.region,int(person_id))
						if not record.is_empty(): life.community.remember(record,"meeting_"+identifier,"Sohbete katıldım." if meeting.leader_present else "Lider yeterince kalmadı; bekleyip ayrıldım.",2 if meeting.leader_present else -3)
			if meeting.has("worship") and meeting.venue!="square" and meeting.region==state.data.region_id:
				# Keep indoor guests until they physically reach the south ENTRY.
				meeting.exiting_ids = meeting.attendee_ids.duplicate()
				meeting.next_exit_at = now
				meeting.departed_count = 0
				meeting.exit_started_at = now
			else:
				release(meeting)
			meeting.status = "finished"
			if meeting.get("repeat",false): additions.append(meeting.duplicate(true))
	for previous in additions:
		var next_at: float = float(previous.starts_at)+1440
		if next_at <= now: next_at += (floorf((now-next_at)/1440)+1)*1440
		var weekdays: Array = previous.get("weekdays",[0,1,2,3,4,5,6])
		for attempt in range(7):
			if int(floorf(next_at/1440))%7 in weekdays: break
			next_at += 1440
		var created: Dictionary = life.messages.schedule(previous.region,next_at)
		if not created.ok:
			game._event("Tekrarlayan toplantı yeniden planlanamadı: "+str(created.reason))
			continue
		var meeting: Dictionary = state.data.meetings[created.id]
		meeting.merge({"custom":true,"venue":previous.venue,"kind":previous.kind,"repeat":true,"decisions":{},"positions":{},"leader_present":false,"rewarded":false})
		meeting.notified_ids = previous.notified_ids.duplicate()
		meeting.weekdays = weekdays.duplicate()

func release(meeting: Dictionary) -> void:
	if meeting.region != state.data.region_id: return
	for person in game.villagers:
		if person.move_mode in ["life_gathering","life_complaint"] or person.data.get("gathering_venue","") == meeting.venue:
			person.data.erase("gathering_venue")
			person.visible = not person.data.get("dead",false)
			person.go_to(person.position,"routine")

func guests() -> Array:
	if game.inside_home and game.v07_home.current_floor>0: return []
	var found: Array = []
	for meeting in state.data.meetings.values():
		# After the 30-minute ceremony, remain visible in the interior until
		# each guest walks back to the same south door the player uses.
		if meeting.has("worship") and meeting.get("status","")=="finished" and meeting.region==state.data.region_id and meeting.venue==life.home_id:
			var line: Array = meeting.get("exiting_ids",[])
			for person_id in line:
				var live_profile: Dictionary = life.regions.profile(str(meeting.region),int(person_id))
				if live_profile.is_empty() or live_profile.get("dead",false): continue
				if person_id==line[0]:
					var start: Dictionary = meeting.positions.get(str(int(person_id)),{})
					found.append({"id":int(person_id),"x":game.v07_home.ENTRY.x,"y":game.v07_home.ENTRY.y,"from_x":float(start.get("x",640.0)),"from_y":float(start.get("y",420.0)),"seated":false,"can_sit":false,"worship_seated":false,"action":"","leaving_worship":true})
				else:
					var seat: Dictionary = meeting.positions.get(str(int(person_id)),{}).duplicate(true)
					if seat.is_empty(): continue
					seat.id = int(person_id)
					seat.can_sit = true
					seat.worship_seated = true
					seat.action = ""
					found.append(seat)
			continue
		if not meeting.get("custom",false) or meeting.region != state.data.region_id or meeting.venue != life.home_id: continue
		# Early entrants are indoors and seated, but the actual prayer timer has
		# NOT begun. Never mark a scheduled service as gathering in this branch.
		var early_waiting: bool = meeting.has("worship") and meeting.status=="scheduled" and not meeting.attendee_ids.is_empty()
		if meeting.status!="gathering" and not early_waiting: continue
		for person_id in meeting.attendee_ids:
			var profile: Dictionary = life.regions.profile(meeting.region,int(person_id))
			if profile.get("dead",false): continue
			var seat: Dictionary = meeting.positions.get(str(int(person_id)),{}).duplicate()
			if seat.is_empty(): continue
			seat.id = int(person_id)
			# Live FurnitureSeats.assign picks the actual unoccupied rug/cushion spot.
			# A meeting created before the player entered has no seat_id yet.
			seat.can_sit = true
			seat.prefer_standing = not meeting.has("worship") and life.conversation.data().active and state.now()-float(meeting.starts_at)>10
			seat.action = "worship" if meeting.has("worship") and meeting.status=="gathering" else ""
			seat.waiting_for_worship = early_waiting
			seat.worship_seated = meeting.has("worship")
			seat.uniform = profile.get("uniform",{})
			if not life.calls.queue.is_empty() and int(life.calls.queue[0].id) == int(person_id):
				seat.x = 640.0
				seat.y = 280.0
				seat.seated = false
				seat.can_sit = false
			found.append(seat)
	found.append_array(life.escort.guests(found))
	for sheltered in life.seasonal.guests():
		if not found.any(func(guest): return int(guest.id)==int(sheltered.id)): found.append(sheltered)
	# An authored public inn hosts optional evening visitors, even without
	# a scheduled sermon. A scheduled meeting still takes priority by NPC ID.
	if game.inside_home and state.data.properties.get(life.home_id,{}).get("building_kind","")=="han":
		var hour: int = int(game.minute/60.0)
		if hour>=20 and hour<23:
			var count := 0
			for resident in game.villagers:
				if count>=12: break
				if resident.move_mode!="tavern" or resident.data.get("dead",false) or int(resident.data.get("age",0))<18: continue
				if resident.position.distance_to(game.player.position)>210: continue
				var identifier: int = int(resident.data.id)
				if found.any(func(guest): return int(guest.id)==identifier): continue
				found.append({"id":identifier,"x":300.0+float(count%5)*140.0,"y":325.0+float(count/5)*65.0,"seated":false,"can_sit":true,"action":""})
				count += 1
	if game.inside_home:
		found.append_array(life.conversation.departure_guests())
		found = life.lodge.adjust_guests(found)
		var assigned: Array = game.v07_home.seats.assign(found)
		assigned.append_array(life.personal_prayer.npc_guests())
		return assigned
	return found
