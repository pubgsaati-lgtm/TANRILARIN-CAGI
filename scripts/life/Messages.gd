extends "res://scripts/life/LifeService.gd"

func schedule(region: String, starts_at: float) -> Dictionary:
	if catalog.entries.get(region,{}).get("kind") != "region" or not is_finite(starts_at) or starts_at <= state.now(): return result(false,"Gelecekte bir zaman seç.")
	var serial := int(state.data.receipts.get("meeting_serial",0))+1
	state.data.receipts.meeting_serial = serial
	var identifier := "meeting_"+str(serial)
	state.data.meetings[identifier] = {"region":region,"starts_at":starts_at,"status":"scheduled","notified_ids":[],"attendee_ids":[]}
	return {"ok":true,"reason":"Toplantı planlandı; haberci göndermeyi unutma.","id":identifier}

func send(identifier: String) -> Dictionary:
	if not state.data.meetings.has(identifier) or state.data.messages.has(identifier) or game.coins < 2: return result(false,"Haber zaten gönderildi veya 2 altın eksik.")
	if state.data.meetings[identifier].status != "scheduled": return result(false,"Toplantı geçti.")
	game.coins -= 2
	var travel_minutes := 90.0 if life.community.has_role("messenger",state.data.region_id) else 120.0
	state.data.messages[identifier] = {"due":state.now()+travel_minutes,"delivered":false}
	return result(true,"Haberci yola çıktı. %d dakika." % travel_minutes)

func advance(now: float) -> void:
	for identifier in state.data.messages:
		var message: Dictionary = state.data.messages[identifier]
		if message.delivered or now < float(message.due): continue
		message.delivered = true
		var meeting: Dictionary = state.data.meetings[identifier]
		if float(message.due) > float(meeting.starts_at): continue
		for record in life.regions.people(meeting.region):
			if record.get("follower",false) and not record.get("dead",false): meeting.notified_ids.append(int(record.id))
	for identifier in state.data.meetings:
		var meeting: Dictionary = state.data.meetings[identifier]
		if meeting.get("custom",false): continue
		if meeting.status == "scheduled" and now >= float(meeting.starts_at):
			meeting.status = "gathering"
			for person_id in meeting.notified_ids:
				if life.operations.reserved(str(meeting.region)+":"+str(int(person_id))): continue
				var record: Dictionary = life.regions.profile(meeting.region,int(person_id))
				if record.is_empty() or record.get("dead",false) or not record.get("follower",false) or int(record.get("attack_target",-1)) != -1: continue
				if meeting.region == state.data.region_id:
					var person = npc(int(person_id))
					if person != null and not game.omens.reserved(person): person.go_to(life.zones.center(meeting.region,"meeting"),"life_meeting")
				else: meeting.attendee_ids.append(int(person_id))
		if meeting.status == "gathering":
			if meeting.region == state.data.region_id:
				for person_id in meeting.notified_ids:
					if life.operations.reserved(str(meeting.region)+":"+str(int(person_id))): continue
					var person = npc(int(person_id))
					if person != null and not person.data.get("dead",false) and person.data.get("follower",false) and person.move_mode not in ["attack","flee","down","life_call"] and not game.omens.reserved(person): person.go_to(life.zones.center(meeting.region,"meeting"),"life_meeting")
					if person != null and not person.data.get("dead",false) and person.move_mode == "life_meeting" and person.position.distance_to(life.zones.center(meeting.region,"meeting")) < 65 and not meeting.attendee_ids.has(int(person_id)): meeting.attendee_ids.append(int(person_id))
			else:
				for person_id in meeting.notified_ids:
					if life.operations.reserved(str(meeting.region)+":"+str(int(person_id))): continue
					var record: Dictionary = life.regions.profile(meeting.region,int(person_id))
					if not record.is_empty() and not record.get("dead",false) and record.get("follower",false) and int(record.get("attack_target",-1)) == -1 and not meeting.attendee_ids.has(int(person_id)): meeting.attendee_ids.append(int(person_id))
			if now >= float(meeting.starts_at)+120:
				meeting.status = "finished"
				game._event("Toplantı · "+str(meeting.region)+": %d mürit katıldı." % meeting.attendee_ids.size())
				if meeting.region == state.data.region_id:
					for person in game.villagers:
						if person.move_mode == "life_meeting": person.go_to(person.position,"routine")
