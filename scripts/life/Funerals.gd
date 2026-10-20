extends "res://scripts/life/LifeService.gd"

func ceremony(profile: Dictionary) -> Dictionary:
	if profile.get("dead",false) or int(profile.get("age",26))<15 or int(profile.get("life_hunger",0))>=80: return {}
	if life.escort.reserved(profile) or life.operations.reserved(str(profile.get("uid",""))) or life.gatherings.reserved(int(profile.id)): return {}
	for record in life.powers.data().deaths.values():
		if record.region!=state.data.region_id or str(record.household).is_empty() or record.household!=profile.get("household_id",""): continue
		var window := int(record.get("ceremony_window",60))
		if state.now()>=float(record.burial_at)-window and state.now()<float(record.burial_at)+window: return record
	return {}

func reserved(profile: Dictionary) -> bool:
	return not ceremony(profile).is_empty()

func tick() -> void:
	for person in game.villagers:
		var record: Dictionary = ceremony(person.data)
		if record.is_empty():
			if person.move_mode=="life_funeral": person.go_to(person.position,"routine")
			continue
		if person.move_mode in ["attack","flee","defend","down","life_escape"] or game.omens.reserved(person) or person in game.audience: continue
		var destination: Vector2 = life.burials.position_for(record)+Vector2((int(person.data.id)%5-2)*20,30)
		if person.move_mode!="life_funeral" or person.destination.distance_to(destination)>5: person.go_to(destination,"life_funeral")
		if person.position.distance_to(destination)>25: continue
		if not record.has("funeral_attendees"): record.funeral_attendees = []
		var uid: String = person.data.get("uid","")
		if uid in record.funeral_attendees: continue
		record.funeral_attendees.append(uid)
		life.community.remember(person.data,"funeral:"+str(record.uid),record.name+" için mezarlıkta vedalaştım.",0)
		person.say("Huzur içinde uyu.",4)
