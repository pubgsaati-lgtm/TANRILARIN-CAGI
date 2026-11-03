extends "res://scripts/life/LifeService.gd"

const TERMINAL := ["finished","cancelled","quarantine"]

func has_active() -> bool:
	for job in state.data.operations.values():
		if job.stage not in TERMINAL: return true
	return false

func ensure_world() -> void:
	for region in ["karakuyu","sile"]:
		if region == state.data.region_id or state.data.regions.has(region): continue
		var world = load("res://scripts/World.gd").new()
		world.configure_region(catalog.entries[region])
		var records: Array = []
		for index in range(int(catalog.entries[region].population)):
			var record: Dictionary = life.regions.templates[index].duplicate(true)
			var door: Vector2 = world.home_door(index)
			record.id = index
			record.uid = region+":"+str(index)
			if region == "sile": record.name = ["Selim","Elif","Tahir","Dilan","Cem","İpek"][index%6]
			record.x = door.x
			record.y = door.y
			record.home_x = door.x
			record.home_y = door.y
			record.inside = false
			record.life_statuses = {}
			record.life_hunger = 35 if index%3 == 1 else 0
			record.life_aid = 0
			record.household_id = region+".family_"+str(index/2)
			if index == 0: life.requests.add_status(record,"illness",30,-1)
			if index == 2: life.requests.add_status(record,"wound",25,-1)
			records.append(record)
			var home: String = region+".home_"+str(index)
			if not state.data.properties.has(home): state.data.properties[home] = {"name":record.name+" Hanesi","region":region,"x":door.x,"y":door.y,"owners":[index],"residents":[index],"layout":[],"furnished":false,"damage":0,"history":[],"price":24 if index == 4 else 0,"fire_lit":false,"built":true}
		state.data.regions[region] = {"people":records}
		world.free()

func profile(uid: String) -> Dictionary:
	for region in ["karakuyu","sile"]:
		for person in life.regions.people(region):
			if str(person.get("uid","")) == uid and not person.has("moved_to"): return person
	var parts := uid.split(":")
	if parts.size() != 2 or not parts[1].is_valid_int(): return {}
	return life.regions.profile(parts[0],int(parts[1]))

func reserved(uid: String) -> bool:
	if uid.is_empty(): return false
	if life.get("road_party")!=null and life.road_party.reserved(uid): return true
	if life.get("leadership")!=null and (life.leadership.reserved(uid) or str(life.leadership.data().represented_by_player)==uid): return true
	for job in state.data.operations.values():
		if job.stage in TERMINAL: continue
		if job.actor == uid: return true
		var actor: Dictionary = profile(str(job.actor))
		if not actor.is_empty() and str(actor.get("uid","")) == str(profile(uid).get("uid",uid)): return true
	return false

func directory(search: String = "", filter: String = "all") -> Array[Dictionary]:
	ensure_world()
	var found: Array[Dictionary] = []
	var needle: String = life.calls.fold(search)
	for region in ["karakuyu","sile"]:
		for record in life.regions.people(region):
			if record.get("dead",false): continue
			var uid: String = region+":"+str(int(record.id))
			var known: bool = bool(state.data.known_people.get(str(record.get("uid",uid)),false))
			if not known: continue
			var relation := "unknown"
			if known: relation = "follower" if record.get("follower",false) else ("friendly" if int(record.get("trust",0)) >= 60 else ("hostile" if int(record.get("trust",0)) < 30 else "neutral"))
			if filter != "all" and filter != relation: continue
			if not needle.is_empty() and not life.calls.fold(str(record.name)+" "+catalog.entries[region].name).contains(needle): continue
			found.append({"uid":uid,"id":int(record.id),"region":region,"name":record.name,"relation":relation,"known":known})
	return found

func target_valid(entry: Dictionary, target: Dictionary) -> bool:
	var region: String = target.get("region",state.data.region_id)
	if region not in ["karakuyu","sile"]: return false
	if entry.operation == "rain": return region == state.data.region_id
	if entry.operation == "fire":
		var property: Dictionary = state.data.properties.get(target.get("property",""),{})
		return property.get("region") == region and property.get("built",false) and not property.has("burn_until")
	var record: Dictionary = life.regions.profile(region,int(target.get("npc",-1)))
	if record.is_empty() or record.get("dead",false): return false
	if not state.data.known_people.get(str(record.get("uid",region+":"+str(int(record.id)))),false): return false
	return entry.operation != "heal" or life.requests.has_status(record,"illness") or life.requests.has_status(record,"wound")

func start(identifier: String, target: Dictionary, method: String, confirmed: bool, actor: String = "") -> Dictionary:
	if life.get("knowledge")!=null and not life.knowledge.knows(identifier): return life.knowledge.can_cast(identifier)
	ensure_world()
	var entry: Dictionary = catalog.entries.get(identifier,{})
	if busy() or entry.get("kind") != "effect" or method not in entry.get("methods",["direct"]): return result(false,"Bu yöntem kullanılamıyor.")
	if method == "direct": return life.effects.cast(identifier,target,confirmed)
	if not target_valid(entry,target): return result(false,"Hedef uygun değil.")
	if entry.operation in ["fire","nightmare","assault"] and not confirmed: return result(false,"Zararlı işlemi onayla.")
	var region: String = target.get("region",state.data.region_id)
	if method == "follower":
		var member := profile(actor)
		if member.is_empty() or not member.get("follower",false) or member.get("dead",false) or reserved(actor): return result(false,"Uygun, boşta bir mürit seç.")
		if not actor.begins_with(region+":"): return result(false,"Bu görev için hedef köydeki bir müridi seç.")
		if int(member.get("attack_target",-1)) != -1: return result(false,"Mürit çatışmada.")
		if target.get("npc",-1) == int(member.id): return result(false,"Mürit kendisine saldıramaz.")
		if region == state.data.region_id:
			var person = npc(int(member.id))
			if life.home_visitors.reserved(person.data): return result(false,"Mürit kapı ziyaretiyle meşgul.")
			if person.move_mode in ["attack","flee","down","life_call","life_meeting"] or game.omens.reserved(person): return result(false,"Mürit başka bir işle meşgul.")
	if game.mana < int(entry.mana): return result(false,"Mana yetersiz.")
	for item in entry.costs:
		if life.economy.count(item) < int(entry.costs[item]): return result(false,"Malzeme yetersiz.")
	game.mana -= int(entry.mana)
	for item in entry.costs: game.omens.rules.set_amount(item,life.economy.count(item)-int(entry.costs[item]))
	var serial := int(state.data.receipts.get("operation_serial",0))+1
	state.data.receipts.operation_serial = serial
	var job_id := "operation_"+str(serial)
	var payload := target.duplicate(true)
	payload.region = region
	if entry.operation == "fire": payload.owners = state.data.properties[payload.property].owners.duplicate()
	state.data.operations[job_id] = {"id":job_id,"definition":entry.duplicate(true),"target":payload,"region":region,"actor":actor,"method":method,"stage":"delivery" if method == "follower" else "preparation","created":state.now(),"due":state.now()+(120 if method == "follower" and region != state.data.region_id else int(entry.get("preparation",20))),"roll":randi_range(1,100),"accept_roll":randi_range(1,100),"report_roll":randi_range(1,100),"applied":false,"accepted":false,"reason":"Başlatıldı; malzemeler ayrıldı."}
	game.v07_fx.emit_spell(game.player.position,12)
	return {"ok":true,"reason":"İşlem başlatıldı. Menüyü kapatınca zaman ilerler.","id":job_id}

func cancel(identifier: String) -> Dictionary:
	var job: Dictionary = state.data.operations.get(identifier,{})
	if job.is_empty() or job.stage in TERMINAL or job.applied: return result(false,"Bu işlem iptal edilemez.")
	finish(job,"cancelled","İptal edildi; harcanan kaynaklar geri verilmedi.")
	return result(true,job.reason)

func finish(job: Dictionary, stage: String, reason: String) -> void:
	job.stage = stage
	job.reason = reason
	if not job.actor.is_empty() and job.region == state.data.region_id:
		var member := profile(job.actor)
		var person = npc(int(member.get("id",-1)))
		if person != null and person.move_mode == "life_operation": person.go_to(person.position,"routine")

func destination(job: Dictionary) -> Vector2:
	if job.target.has("property"): return point(state.data.properties.get(job.target.property,{}))
	var person = npc(int(job.target.get("npc",-1))) if job.region == state.data.region_id else null
	return person.position if person != null else point(life.regions.profile(job.region,int(job.target.get("npc",-1))))

func advance(now: float) -> void:
	for job in state.data.operations.values():
		if job.stage in TERMINAL: continue
		if not catalog.entries.has(job.definition.get("id","")):
			finish(job,"quarantine","İçerik tanımı kaldırılmış; işlem durduruldu.")
			continue
		if job.method == "follower" and not job.applied:
			var member := profile(job.actor)
			if member.is_empty() or member.get("dead",false) or not member.get("follower",false) or int(member.get("attack_target",-1)) != -1:
				finish(job,"cancelled","Görevli öldü, ayrıldı veya çatışmaya girdi.")
				continue
		for transition in range(8):
			if job.stage in TERMINAL or now < float(job.due): break
			var at: float = job.due
			match job.stage:
				"delivery":
					var member := profile(job.actor)
					var threshold := clampi(int(member.get("loyalty",0))+int(member.get("fear",0))/4-15,5,100)
					var victim: Dictionary = life.regions.profile(job.region,int(job.target.get("npc",-1)))
					if not victim.is_empty() and victim.get("household_id","?") == member.get("household_id",""): threshold -= 30
					if job.target.has("property"):
						for owner in state.data.properties.get(job.target.property,{}).get("owners",[]):
							var owner_profile: Dictionary = life.regions.profile(job.region,int(owner))
							if not owner_profile.is_empty() and owner_profile.get("household_id","?") == member.get("household_id",""):
								threshold -= 30
								break
					job.accepted = int(job.accept_roll) <= threshold
					if not job.accepted:
						if int(job.report_roll) <= maxi(5,50-int(member.get("loyalty",0))):
							state.data.evidence[job.id+"_report"] = {"kind":"report","issuer":"player","witness":job.actor,"at":at,"region":job.region}
							game.suspicion = mini(100,game.suspicion+10)
						finish(job,"cancelled","Mürit emri reddetti; sadakat veya hedefle bağı yeterli değil.")
						break
					job.stage = "preparation"
					job.due = at+float(job.definition.get("preparation",20))
				"preparation":
					job.stage = "travel" if job.method == "follower" else "effect"
					job.due = at+(120 if job.method == "follower" else (float(job.definition.get("delay",180)) if job.method == "delayed" else 1))
					job.reason = "Yolculuk" if job.method == "follower" else "İşaret hazır; etki bekleniyor."
					if job.method != "follower" and job.region == state.data.region_id: game.v07_fx.emit_spell(destination(job),16)
				"travel":
					if job.region == state.data.region_id:
						var member := profile(job.actor)
						var person = npc(int(member.id))
						if person.move_mode in ["attack","flee","down","life_escape"]:
							finish(job,"cancelled","Görevli tehlike nedeniyle görevi bıraktı.")
							break
						person.go_to(destination(job),"life_operation")
						if person.position.distance_to(destination(job)) > 70:
							if now > float(job.created)+1440: finish(job,"cancelled","Yol kapalı; görev zaman aşımına uğradı.")
							break
					job.stage = "effect"
					job.due = maxf(at,now) if job.region == state.data.region_id else at
				"effect":
					if job.target.has("owners") and job.target.owners != state.data.properties.get(job.target.get("property",""),{}).get("owners",[]):
						finish(job,"cancelled","Mülkün sahibi değişti; yeni sahibine zarar verilmedi.")
						break
					if not target_valid(job.definition,job.target):
						finish(job,"cancelled","Hedef artık uygun değil.")
						break
					job.applied = true
					job.reason = "Girişim başarısız oldu."
					if int(job.roll) <= int(job.definition.chance):
						var outcome: Dictionary = life.effects.apply_effect(job.definition,job.target,at,job.actor)
						job.reason = outcome.reason
					job.stage = "return"
					job.due = at+(120 if job.region != state.data.region_id or job.method == "follower" else 1)
				"return":
					if job.method == "follower" and job.region == state.data.region_id:
						var member := profile(job.actor)
						var person = npc(int(member.get("id",-1)))
						if person != null and not member.get("dead",false):
							var home := Vector2(float(member.home_x),float(member.home_y))
							person.go_to(home,"life_operation")
							if person.position.distance_to(home) > 70 and now < float(job.created)+2880: break
					finish(job,"finished",job.reason)
					game._event("Operasyon raporu: "+job.definition.name+" · "+job.reason)

func record_evidence(target: Dictionary, actor: String, at: float) -> void:
	var region: String = target.get("region",state.data.region_id)
	var location := destination({"target":target,"region":region})
	var witnesses: Array = []
	for record in life.regions.people(region):
		if record.get("dead",false) or record.get("inside",false): continue
		var person = npc(int(record.id)) if region == state.data.region_id else null
		if person != null and not person.visible: continue
		var position: Vector2 = person.position if person != null else point(record)
		if position.distance_to(location) > 160: continue
		var uid := region+":"+str(int(record.id))
		if uid != actor: witnesses.append(uid)
	var identified := not actor.is_empty() and not witnesses.is_empty()
	if actor == "player" and (game.inside_home or game.player.position.distance_to(location)>160): identified = false
	var serial := int(state.data.receipts.get("evidence_serial",0))+1
	state.data.receipts.evidence_serial = serial
	state.data.evidence["evidence_"+str(serial)] = {"kind":"witness" if identified else "event","actor":actor if identified else "","issuer":"player" if identified and actor == "player" else "","witnesses":witnesses,"at":at,"region":region}
	if identified and actor == "player": game.suspicion = mini(100,game.suspicion+15)
	if identified and actor != "player":
		var perpetrator: Dictionary = profile(actor)
		if perpetrator.has("uniform") and perpetrator.get("uniform_mode","") == "daily":
			state.data.evidence["evidence_"+str(serial)].recognized_uniform = true
			game.respect = maxi(0,game.respect-3)
			life.community.spread("Cübbeli bir üye olaya karışmış; liderin emir verdiği kanıtlanmış değil.")
	if identified and region == state.data.region_id:
		var victim_id := int(target.get("npc",-1))
		if target.has("property"):
			var residents: Array = state.data.properties[target.property].residents
			if not residents.is_empty(): victim_id = int(residents[0])
		var victim = npc(victim_id)
		if victim != null: game.society.report_crime(victim,-2 if actor == "player" else int(profile(actor).get("id",-1)),false)
