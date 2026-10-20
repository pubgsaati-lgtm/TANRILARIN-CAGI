extends "res://scripts/life/LifeService.gd"

const CAUSES := {"unknown":"Bilinmiyor","fire":"Yangın","murder":"Öldürülme","ritual":"Ritüel","illness":"Hastalık","old_age":"Yaşlılık","hunger":"Açlık","accident":"Kaza"}

func advance(now: float) -> void:
	var deaths: Dictionary = life.powers.data().deaths
	for region in catalog.entries:
		if catalog.entries[region].kind!="region": continue
		for person in life.regions.people(region):
			if not person.get("dead",false) or person.has("moved_to"): continue
			var uid: String = person.get("uid",region+":"+str(person.id))
			if deaths.has(uid): continue
			var slot := 0
			for record in deaths.values():
				if record.region==region: slot = maxi(slot,int(record.slot)+1)
			var cause: String = person.get("death_cause","unknown")
			if not CAUSES.has(cause): cause = "unknown"
			deaths[uid] = {"uid":uid,"name":str(person.name),"region":region,"cause":cause,"household":str(person.get("household_id","")),"at":int(now),"burial_at":int(now)+int(life.tuning.config.burials.delay),"slot":slot,"buried":false,"ceremony_window":int(life.tuning.config.burials.ceremony_window)}
			deaths[uid].age = int(person.get("age",-1))
			var location: Vector2 = life.zones.grave_location(region,slot)
			deaths[uid].grave_x = int(location.x)
			deaths[uid].grave_y = int(location.y)
			life.events.dispatch("death",uid,"death:"+uid)
			for relative in life.regions.people(region):
				if relative.get("dead",false) or deaths[uid].household.is_empty() or relative.get("household_id","")!=deaths[uid].household: continue
				life.requests.add_status(relative,"grief",50,4320)
				life.community.remember(relative,"death:"+uid,person.name+" hayatını kaybetti.",0)
	for record in deaths.values():
		if record.buried or now<float(record.burial_at): continue
		record.buried = true
		game._event(record.name+" köy mezarlığına defnedildi.")
		if record.region==state.data.region_id:
			life.districts.apply()
			game.world._build_navigation()

func position_for(record: Dictionary) -> Vector2:
	if record.has("grave_x") and record.has("grave_y"): return Vector2(record.grave_x,record.grave_y)
	return preload("res://scripts/life/WorldSites.gd").grave(int(record.slot))

func nearby_grave() -> String:
	if game.inside_home: return ""
	for uid in life.powers.data().deaths:
		var record: Dictionary = state.data.living.deaths[uid]
		if record.region==state.data.region_id and record.buried and game.player.position.distance_to(position_for(record))<38: return uid
	return ""

func pray(uid: String) -> Dictionary:
	var record: Dictionary = life.powers.data().deaths.get(uid,{})
	if record.is_empty() or record.region!=state.data.region_id or not record.buried or game.inside_home or busy() or game.player.position.distance_to(position_for(record))>55: return result(false,"Mezarın yanına yaklaş.")
	if not life.powers.reward("grave_prayer",uid): return result(false,"Bu mezardaki duanın güç kazanımı bugün alındı.")
	for relative in life.regions.people(record.region):
		if not relative.get("dead",false) and not record.household.is_empty() and relative.get("household_id","")==record.household:
			life.community.remember(relative,"grave_prayer:"+uid+":"+str(game.day),record.name+" için dua etti.",1)
	game._advance_time(10)
	life.player_action.play("grave")
	return result(true,record.name+" için dua ettin.")
