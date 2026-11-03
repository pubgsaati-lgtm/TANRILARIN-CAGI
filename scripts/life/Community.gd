extends "res://scripts/life/LifeService.gd"

const EQUIPMENT := {"megaphone":15,"microphone":20,"speaker":30,"workshop":25}

func data() -> Dictionary:
	if state.data.community.is_empty():
		state.data.community = {"enabled":false,"equipment":{},"uniform":{"style":"robe","primary":"bordeaux","secondary":"gold","emblem":"star"},"garments":[],"uniform_stock":0,"production":{},"complaints":[],"rumors":[],"last_day":game.day,"broadcast":{},"settings":{"mode":"normal","volume":50}}
	return state.data.community

func initialize() -> void:
	data()
	for person in game.villagers:
		if not person.data.has("employment"): person.data.employment = "unemployed" if int(person.data.id)%4 == 0 else "employed"
		if not person.data.has("community_memories"): person.data.community_memories = []
		if not person.data.has("community_role"): person.data.community_role = ""

func enable() -> Dictionary:
	initialize()
	data().enabled = true
	if not state.data.receipts.has("business_day"): state.data.receipts.business_day = int(floorf(state.now()/1440))
	for key in ["household_day","groups_day"]:
		if not state.data.receipts.has(key): state.data.receipts[key] = int(floorf(state.now()/1440))
	life.settlement.initialize()
	return result(true,"Yerleşim ekonomisi açıldı; günlük simülasyon etkin.")

func installed(kind: String) -> bool:
	return data().equipment.get(life.home_id,{}).get(kind,false)

func install(kind: String) -> Dictionary:
	if not EQUIPMENT.has(kind) or not game.inside_home or -1 not in state.data.properties.get(life.home_id,{}).get("owners",[]) or busy(): return result(false,"Ekipmanı sahibi olduğun ev veya dergâhta kur.")
	if installed(kind): return result(false,"Bu ekipman zaten kurulu.")
	if game.coins < int(EQUIPMENT[kind]): return result(false,"Altın yetersiz.")
	game.coins -= int(EQUIPMENT[kind])
	if not data().equipment.has(life.home_id): data().equipment[life.home_id] = {}
	data().equipment[life.home_id][kind] = true
	if kind=="microphone": life.broadcast_equipment.move_microphone()
	game.v07_home.queue_redraw()
	return result(true,"Ekipman kuruldu: "+str({"megaphone":"Megafon","microphone":"Mikrofon","speaker":"Hoparlör","workshop":"Atölye"}.get(kind,kind)))

func design(style: String, primary: String, secondary: String, emblem: String) -> Dictionary:
	return life.tailoring.design(style,primary,secondary,emblem)

func produce(quantity: int) -> Dictionary: return life.tailoring.produce(quantity)
func distribute(identifier: int) -> Dictionary: return life.tailoring.distribute(identifier)

func schedule(clock: String, days: int, kind: String, venue: String, repeat: bool) -> Dictionary:
	return life.gatherings.schedule(clock,days,kind,venue,repeat)

func broadcast(message: String, mode: String, volume: int) -> Dictionary:
	return life.gatherings.broadcast(message,mode,volume)

func remember(profile: Dictionary, key: String, message: String, trust: int) -> void:
	if not profile.has("community_memories"): profile.community_memories = []
	for memory in profile.community_memories:
		if memory.key == key: return
	profile.community_memories.append({"key":key,"text":message,"at":state.now()})
	if profile.community_memories.size() > 40: profile.community_memories.pop_front()
	profile.trust = clampi(int(profile.get("trust",0))+trust,0,100)

func assign(identifier: int, role: String) -> Dictionary:
	var person = npc(identifier)
	if person == null or not person.data.get("follower",false) or person.data.get("dead",false) or life.operations.reserved(str(person.data.get("uid",""))): return result(false,"Uygun mürit seç.")
	if role not in ["","tailor","cook","messenger","host","spokesperson","steward","teacher"]: return result(false,"Görev bilinmiyor.")
	if not role.is_empty() and (not known(person) or not nearby(person) or busy()): return result(false,"Sorumluluğu tanıdığın kişiyle yüz yüze konuş.")
	var decision: Dictionary = life.duty_consent.evaluate(person.data,role)
	if not decision.ok: return decision
	person.data.community_role = role
	return decision

func has_role(role: String, region: String) -> bool:
	for member in life.regions.people(region):
		if member.get("community_role","") == role and member.get("follower",false) and not member.get("dead",false) and not life.operations.reserved(str(member.get("uid",""))) and life.duty_consent.evaluate(member,role).ok: return true
	return false

func spread(message: String) -> void:
	var serial := int(state.data.receipts.get("rumor_serial",0))+1
	state.data.receipts.rumor_serial = serial
	data().rumors.append({"id":"rumor_"+str(serial),"text":message,"region":"sile" if state.data.region_id == "karakuyu" else "karakuyu","due":state.now()+720,"delivered":false})
	if data().rumors.size()>50: data().rumors.pop_front()

func advance(now: float) -> void:
	data()
	life.tailoring.advance(now)
	life.conversation.keep_alive(now)
	life.gatherings.advance(now)
	life.broadcast_network.advance(now)
	if data().enabled:
		life.supply.advance(now)
		life.construction.advance(now)
		life.settlement.advance(now)
		life.households.advance(now)
		life.population.advance(now)
		life.social_groups.advance(now)
	for rumor in data().rumors:
		if rumor.get("delivered",false) or now < float(rumor.due): continue
		rumor.delivered = true
		for profile in life.regions.people(rumor.region):
			if not profile.get("dead",false):
				var hearsay: String = rumor.text
				if int(profile.id)%3 == 0: hearsay = "Abartılı anlatılıyor olabilir: "+hearsay
				remember(profile,rumor.id,"Doğrulanmamış söylenti: "+hearsay,0)

func respond(index: int, response: String) -> Dictionary:
	var complaints: Array = data().complaints
	if index < 0 or index >= complaints.size() or response not in ["lower","stop","apologize","ignore"]: return result(false,"Şikâyet bulunamadı.")
	var complaint: Dictionary = complaints[index]
	if complaint.get("resolved",false): return result(false,"Bu uyarıya cevap verildi.")
	complaint.resolved = true
	var profile: Dictionary = life.regions.profile(complaint.region,int(complaint.npc))
	if response == "lower":
		data().settings.volume = 25
		life.voice.configure(data().settings.mode,25)
	elif response == "stop":
		life.voice.stop()
		life.messages.cancel(str(data().broadcast.get("meeting","")))
		data().broadcast.clear()
	if not profile.is_empty():
		remember(profile,"complaint_"+str(index),"Uyarım dikkate alındı." if response != "ignore" else "Uyarımı dinlemedi.",3 if response != "ignore" else -5)
		if response == "ignore":
			profile.hostility = mini(100,int(profile.get("hostility",0))+15)
			game.suspicion = mini(100,game.suspicion+2)
			spread("Liderin gece yayınları komşuları rahatsız ediyormuş.")
			if int(profile.hostility)>=60: remember(profile,"noise_authority","Gürültüyü köy yönetimine bildirdim.",-2)
			if complaint.region == state.data.region_id and int(profile.hostility) >= 80:
				var person = npc(int(profile.id))
				if person != null and not game.inside_home and not game.conflict.active():
					profile.attack_target = -2
					profile.lethal = false
		else: life.social_groups.mediate(profile)
	return result(true,"Uyarıya cevap verildi.")
