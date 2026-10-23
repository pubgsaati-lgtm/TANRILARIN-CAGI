extends "res://scripts/life/LifeService.gd"

const STAGES := ["carry","dig","lower","cover","prayer","amin","done"]
var rules: Dictionary = preload("res://scripts/life/FuneralRules.gd").load_rules()
var ui

func setup(system) -> void:
	super.setup(system)
	ui = preload("res://scripts/life/FuneralCeremony.gd").new()
	ui.service = self
	game.ui.add_child(ui)

func duration(stage: String) -> float:
	return float(rules.get(stage,0))

func initialize(record: Dictionary) -> void:
	if record.has("funeral_stage"): return
	record.funeral_stage = "done" if record.buried else "queued"
	record.invitation = "none"
	record.stage_at = float(record.at)
	record.invite_until = float(record.burial_at)+float(rules.invitation_timeout)
	record.source_x = float(record.get("grave_x",0))-180
	record.source_y = float(record.get("grave_y",0))+70
	for person in game.villagers:
		if person.data.get("uid","")==record.uid:
			record.source_x = person.position.x
			record.source_y = person.position.y
	var contract: Dictionary = life.powers.data().get("career",{}).get("contract",{})
	if not record.buried and contract.get("region","")==record.region:
		record.invitation = "pending"
		game._event(str(record.name)+" vefat etti. Cenazeyi yönetmen için çağrıldın.")

func active_record() -> Dictionary:
	for record in life.powers.data().deaths.values():
		if record.region==state.data.region_id and record.get("funeral_stage","") in STAGES and not record.buried: return record
	return {}

func invitation() -> Dictionary:
	if not active_record().is_empty(): return {}
	for record in life.powers.data().deaths.values():
		if record.region==state.data.region_id and record.get("invitation","")=="pending" and not record.buried: return record
	return {}

func respond(uid: String, accepted: bool) -> Dictionary:
	var record: Dictionary = invitation()
	if record.get("uid","")!=uid: return result(false,"Çağrı artık açık değil.")
	record.invitation = "accepted" if accepted else "substitute"
	record.invite_until = maxf(float(record.burial_at),state.now())+float(rules.invitation_timeout)
	return result(true,"Mezarlığa gel; defin için hazır olduğunda başlat." if accepted else "Cenazeyi köyün vekil imamı yönetecek.")

func start(uid: String) -> Dictionary:
	var record: Dictionary = life.powers.data().deaths.get(uid,{})
	if record.is_empty() or record.get("invitation","")!="accepted" or record.get("funeral_stage","")!="queued" or not active_record().is_empty(): return result(false,"Bu cenaze henüz hazır değil.")
	if record.region!=state.data.region_id or game.inside_home or game.player.position.distance_to(life.burials.position_for(record))>110 or busy(): return result(false,"Defni başlatmak için mezarlığa yaklaş.")
	begin(record,state.now())
	return result(true,"Cenaze mezarlığa taşınıyor.")

func begin(record: Dictionary, now: float) -> void:
	record.funeral_stage = "carry"
	record.stage_at = now

func advance(now: float) -> void:
	for record in life.powers.data().deaths.values():
		initialize(record)
		if record.buried: continue
		if record.funeral_stage=="queued" and record.invitation in ["pending","accepted"] and now>=float(record.invite_until): record.invitation = "substitute"
		if record.funeral_stage=="queued":
			if now<float(record.burial_at) or record.invitation in ["pending","accepted"]: continue
			var current := active_record()
			if record.region==state.data.region_id and not current.is_empty(): continue
			begin(record,float(record.burial_at) if record.invitation=="none" else float(record.invite_until))
		for step in range(7):
			var stage: String = record.funeral_stage
			if stage=="done": break
			if stage=="amin":
				if record.invitation=="accepted" and now<float(record.stage_at)+float(rules.invitation_timeout): break
				complete(record)
				break
			if now<float(record.stage_at)+duration(stage): break
			record.stage_at = float(record.stage_at)+duration(stage)
			record.funeral_stage = STAGES[STAGES.find(stage)+1]

func amin(uid: String) -> Dictionary:
	var record := active_record()
	if record.get("uid","")!=uid or record.get("funeral_stage","")!="amin" or record.invitation!="accepted": return result(false,"Dua henüz tamamlanmadı.")
	if game.inside_home or game.player.position.distance_to(life.burials.position_for(record))>110: return result(false,"Amin demek için mezarın yanına gel.")
	complete(record)
	return result(true,"Amin. Yakınları taziyeleri kabul ediyor.")

func complete(record: Dictionary) -> void:
	if record.buried: return
	record.buried = true
	record.funeral_stage = "done"
	record.completed_at = state.now()
	game._event(str(record.name)+" köy mezarlığına defnedildi.")
	if record.region==state.data.region_id:
		life.districts.apply()
		game.world._build_navigation()
	tick()

func decision_paused() -> bool:
	var record := active_record()
	return not record.is_empty() and record.get("funeral_stage","")=="amin" and record.get("invitation","")=="accepted" and not game.inside_home and game.player.position.distance_to(life.burials.position_for(record))<=110 and not busy()

func time_scale() -> float:
	var record := active_record()
	return 1.0/maxf(1,float(game.speed_multiplier)) if record.get("funeral_stage","")=="prayer" else 1.0

func ceremony(profile: Dictionary) -> Dictionary:
	if profile.get("dead",false) or int(profile.get("age",26))<15 or int(profile.get("life_hunger",0))>=80: return {}
	if life.escort.reserved(profile) or life.operations.reserved(str(profile.get("uid",""))) or life.gatherings.reserved(int(profile.id)): return {}
	for record in life.powers.data().deaths.values():
		if record.region!=state.data.region_id or str(record.household).is_empty() or record.household!=profile.get("household_id",""): continue
		var stage: String = str(record.get("funeral_stage","queued"))
		if stage in STAGES and stage!="done": return record
		# Relatives return briefly each afternoon during the three-day mourning period.
		if record.buried and state.now()<float(record.at)+float(rules.mourning_days)*1440 and int(game.minute)>=960 and int(game.minute)<980: return record
		if stage=="queued" and state.now()>=float(record.burial_at)-60 and state.now()<float(record.burial_at)+60: return record
	return {}

func reserved(profile: Dictionary) -> bool:
	return not ceremony(profile).is_empty()

func body_position(record: Dictionary) -> Vector2:
	var target: Vector2 = life.burials.position_for(record)
	if record.get("funeral_stage","")!="carry": return target
	var origin := Vector2(float(record.get("source_x",target.x-180)),float(record.get("source_y",target.y+70)))
	return origin.lerp(target,clampf((state.now()-float(record.stage_at))/duration("carry"),0,1))

func tick() -> void:
	for person in game.villagers:
		var record: Dictionary = ceremony(person.data)
		if record.is_empty():
			if person.move_mode=="life_funeral": person.go_to(person.position,"routine")
			continue
		if person.move_mode in ["attack","flee","defend","down","life_escape"] or game.omens.reserved(person) or person in game.audience: continue
		var destination: Vector2 = body_position(record)+Vector2((int(person.data.id)%5-2)*20,30)
		if person.move_mode!="life_funeral" or person.destination.distance_to(destination)>5: person.go_to(destination,"life_funeral")
		if person.position.distance_to(destination)>25: continue
		if not record.has("funeral_attendees"): record.funeral_attendees = []
		var uid: String = person.data.get("uid","")
		if uid in record.funeral_attendees: continue
		record.funeral_attendees.append(uid)
		life.community.remember(person.data,"funeral:"+str(record.uid),str(record.name)+" için mezarlıkta vedalaştım.",0)
		person.say("Huzur içinde uyu.",4)
