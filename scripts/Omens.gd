extends Node

const EVENTS := {"rain":"Yağmur", "snow":"Kar"}
const PLACES := {"meeting":"Toplantı alanı", "shrine":"Sunak", "forest":"Orman açıklığı"}
const OFFERINGS := {"coins":"5 altın", "wood":"3 odun", "mana":"15 mana"}
var game
var prophecy: Dictionary = {}
var ritual: Dictionary = {}
var journal: Array[String] = []
var next_id: int = 1
var prophecy_ready: float = 0.0
var ritual_ready: float = 0.0

func setup(owner_game) -> void:
	game = owner_game

func log_event(message: String) -> void:
	journal.append(message)
	if journal.size() > 30:
		journal.pop_front()
	game.society.log_event(message)

func proclaim(kind: String, days: int) -> void:
	var now: float = game._absolute_minutes()
	if not EVENTS.has(kind) or days < 1 or days > 3:
		return
	if prophecy.get("status","") in ["pending","explanation"] or now < prophecy_ready:
		game._toast("Önce mevcut kehaneti sonuçlandır; yeni ilan için bir gün bekle.")
		return
	if float(game.climate.get("rain" if kind == "rain" else "snowfall")) >= 0.25:
		game._toast("Zaten gerçekleşen hava olayını önceden bildiremezsin.")
		return
	prophecy = {"id":next_id,"kind":kind,"deadline":now+float(days)*1440.0,"status":"pending"}
	next_id += 1
	log_event("KEHANET: %d gün içinde %s görülecek! Halk bu sözü hatırlayacak." % [days,EVENTS[kind]])

func explain(choice: String) -> void:
	if prophecy.get("status","") != "explanation" or choice not in ["admit","reinterpret"]:
		return
	prophecy["status"] = "resolved"
	var honest: bool = choice == "admit"
	for npc in game.villagers:
		if bool(npc.data.get("follower",false)):
			game.society.remember(npc,"prophecy","Yanıldığını kabul etti" if honest else "Tutmayınca kehanetin anlamını değiştirdi",2 if honest else -5,"omen-explain:%d" % prophecy["id"],false)
	game.respect = clampi(game.respect+(1 if honest else -3),0,100)
	log_event("KEHANET AÇIKLAMASI: " + ("Yanıldığını kabul ettin; güvenin bir kısmı onarıldı." if honest else "İşaretin mecaz olduğunu söyledin; müritlerin kuşkusu arttı."))

func site(place: String) -> Vector2:
	match place:
		"meeting": return Vector2(1285,1075)
		"shrine": return Vector2(1250,1032)
		_: return Vector2(850,1060)

func schedule(place: String, hour: int, offering: String, selected: Array) -> void:
	var now: float = game._absolute_minutes()
	if not PLACES.has(place) or not OFFERINGS.has(offering) or hour < 0 or hour > 23:
		return
	if ritual.get("status","") in ["scheduled","gathering","performing"] or now < ritual_ready:
		game._toast("Bir ritüel zaten planlı veya 24 saatlik hazırlık süresi dolmadı.")
		return
	if (place == "meeting" and not game.meeting_built) or (place == "shrine" and not game.shrine_built):
		game._toast("Bu ritüel mekânını önce inşa etmelisin.")
		return
	var ids: Array[int] = []
	for value in selected:
		var participant_id: int = int(value)
		if ids.has(participant_id) or participant_id < 0 or participant_id >= game.villagers.size():
			game._toast("Katılımcı listesi geçersiz; aynı kişiyi iki kez seçemezsin.")
			return
		var profile: Dictionary = game.villagers[participant_id].data
		if bool(profile.get("dead",false)) or not bool(profile.get("follower",false)) or int(profile.get("loyalty",0)) < 30:
			game._toast("Katılımcılar en az 30 sadakatli yaşayan müritler olmalı.")
			return
		ids.append(participant_id)
	if ids.is_empty() or ids.size() > 5:
		game._toast("Bir ile beş arasında mürit seç.")
		return
	var resource: String = {"coins":"coins","wood":"wood","mana":"mana"}[offering]
	var cost: int = {"coins":5,"wood":3,"mana":15}[offering]
	if int(game.get(resource)) < cost:
		game._toast("Adak için yeterli kaynak yok: " + OFFERINGS[offering])
		return
	var due: float = floorf(now/1440.0)*1440.0+float(hour)*60.0
	if due <= now:
		due += 1440.0
	game.set(resource,int(game.get(resource))-cost)
	ritual = {"id":next_id,"place":place,"offering":offering,"participants":ids,"due":due,"status":"scheduled","attending":[]}
	next_id += 1
	ritual_ready = now+1440.0
	log_event("RİTÜEL: %s, %d. gün %02d:00. Adak ayrıldı: %s. Başlangıçta alanda bulun!" % [PLACES[place],int(due/1440.0)+1,hour,OFFERINGS[offering]])

func chance(place: String, hour: int, offering: String, count: int, season: String, rain: float, wind: float) -> int:
	var score: int = 35+count*8
	score += 12 if place == "shrine" else (5 if place == "meeting" else 0)
	if place == "forest":
		score += 12 if season == "İlkbahar" else (-10 if season == "Kış" else 5)
	score += 8 if hour >= 20 or hour < 6 else 0
	score += {"coins":8,"wood":6,"mana":10}.get(offering,0)
	score += 8 if game.society.doctrine.has("gizem") else 0
	score -= roundi(rain*20.0+wind*15.0)
	return clampi(score,10,90)

func eligible(npc) -> bool:
	return not bool(npc.data.get("dead",false)) and bool(npc.data.get("follower",false)) and int(npc.data.get("loyalty",0)) >= 30 and int(npc.data.get("attack_target",-1)) == -1 and npc.move_mode != "down"

func reserved(npc) -> bool:
	return ritual.get("status","") in ["gathering","performing"] and ritual.get("participants",[]).has(int(npc.data["id"])) and eligible(npc)

func advance(now: float) -> void:
	if prophecy.get("status","") == "pending":
		var deadline: float = float(prophecy["deadline"])
		var axis: String = "rain" if prophecy["kind"] == "rain" else "snowfall"
		if now <= deadline and float(game.climate.get(axis)) >= 0.25:
			prophecy["status"] = "fulfilled"
			prophecy_ready = now+1440.0
			game.fame = mini(100,game.fame+5)
			log_event("KEHANET GERÇEKLEŞTİ: %s görüldü. +5 ün." % EVENTS[prophecy["kind"]])
		elif now >= deadline:
			prophecy["status"] = "explanation"
			prophecy_ready = now+1440.0
			game.fame = maxi(0,game.fame-3)
			for npc in game.villagers:
				if bool(npc.data.get("follower",false)):
					game.society.remember(npc,"prophecy","Kehaneti gerçekleşmedi; açıklama bekliyorum",-5,"omen-fail:%d" % prophecy["id"],false)
			log_event("KEHANET BOŞA ÇIKTI: Müritler açıklama bekliyor. J → Kehanet / Ritüel.")
	var state: String = str(ritual.get("status",""))
	if state not in ["scheduled","gathering","performing"]:
		return
	var due: float = float(ritual["due"])
	var location: Vector2 = site(str(ritual["place"]))
	if state == "scheduled" and now >= due-60.0:
		ritual["status"] = "gathering"
		for participant_id in ritual["participants"]:
			var npc = game.villagers[int(participant_id)]
			if eligible(npc):
				if game.visitor == npc:
					game.visitor = null
				npc.go_to(location+Vector2(int(participant_id)*10-20,30),"ritual")
		log_event("RİTÜEL: Seçilen müritler alana yürüyor.")
	if ritual["status"] == "gathering" and now >= due:
		var attending: Array[int] = []
		for participant_id in ritual["participants"]:
			var npc = game.villagers[int(participant_id)]
			if eligible(npc) and npc.visible and npc.position.distance_to(location) < 160.0:
				attending.append(int(participant_id))
		ritual["attending"] = attending
		if attending.is_empty() or game.player.position.distance_to(location) > 160.0 or game.conflict.active() or game.inside_home:
			finish(false,"Lider veya katılımcılar zamanında gelmedi ya da çatışma çıktı.")
			return
		game._abort_sermon()
		ritual["status"] = "performing"
		ritual["chance"] = chance(ritual["place"],int(due/60.0)%24,ritual["offering"],attending.size(),game._season(),game.climate.rain,game.climate.wind)
		ritual["end"] = now+20.0
		game.v07_fx.call("emit_spell",location,24)
		log_event("RİTÜEL BAŞLADI: 20 oyun dakikası alanda kal. Başarı olasılığı %%%d." % ritual["chance"])
	if ritual["status"] == "performing":
		if game.player.position.distance_to(location) > 160.0 or game.conflict.active() or game.inside_home:
			finish(false,"Tören alanı terk edildi veya kavga töreni bozdu.")
			return
		for participant_id in ritual["attending"]:
			var npc = game.villagers[int(participant_id)]
			if not eligible(npc) or npc.position.distance_to(location) > 160.0:
				finish(false,"Bir katılımcı töreni yarıda bıraktı.")
				return
		if now >= float(ritual["end"]):
			var roll: int = posmod(int(ritual["id"])*37+int(due/60.0)*13,100)
			finish(roll < int(ritual["chance"]),"Mevsim, saat, adak, katılımcılar ve hava sonucu belirledi.")

func finish(success: bool, reason: String) -> void:
	ritual["status"] = "succeeded" if success else "failed"
	ritual["result"] = reason
	game.respect = clampi(game.respect+(4 if success else -2),0,100)
	for participant_id in ritual.get("participants",[]):
		var npc = game.villagers[int(participant_id)]
		game.society.remember(npc,"ritual","Ritüelimiz karşılık buldu" if success else "Tören boşa çıktı: "+reason,4 if success else -3,"ritual:%d" % ritual["id"],false)
		if npc.move_mode == "ritual":
			npc.go_to(npc.position,"routine")
	log_event(("RİTÜEL BAŞARILI: " if success else "RİTÜEL BAŞARISIZ: ")+reason)
	game._update_routines()
	game._update_ritual_marker()

func next_checkpoint(now: float, end: float) -> float:
	var checkpoints: Array = []
	if prophecy.get("status","") == "pending":
		checkpoints.append(float(prophecy["deadline"]))
	if ritual.get("status","") in ["scheduled","gathering"]:
		checkpoints.append(float(ritual["due"])-60.0)
		checkpoints.append(float(ritual["due"]))
	if ritual.get("status","") == "performing":
		checkpoints.append(float(ritual["end"]))
	var result: float = end
	for checkpoint in checkpoints:
		if float(checkpoint) > now+0.0001:
			result = minf(result,float(checkpoint))
	return result

func snapshot() -> Dictionary:
	return {"prophecy":prophecy.duplicate(true),"ritual":ritual.duplicate(true),"journal":journal.duplicate(),"next_id":next_id,"prophecy_ready":prophecy_ready,"ritual_ready":ritual_ready}

func restore(data: Dictionary) -> void:
	prophecy = data.get("prophecy",{}).duplicate(true)
	ritual = data.get("ritual",{}).duplicate(true)
	if not ritual.is_empty():
		for field in ["participants","attending"]:
			var normalized: Array[int] = []
			for participant_id in ritual.get(field,[]):
				normalized.append(int(participant_id))
			ritual[field] = normalized
	journal.assign(data.get("journal",[]))
	next_id = maxi(1,int(data.get("next_id",1)))
	prophecy_ready = float(data.get("prophecy_ready",0.0))
	ritual_ready = float(data.get("ritual_ready",0.0))
	for participant_id in ritual.get("participants",[]):
		if int(participant_id) < 0 or int(participant_id) >= game.villagers.size():
			ritual.clear()
			break
	if ritual.get("status","") in ["gathering","performing"]:
		for participant_id in ritual["participants"]:
			var npc = game.villagers[int(participant_id)]
			if eligible(npc):
				npc.go_to(site(ritual["place"])+Vector2(int(participant_id)*10-20,30),"ritual")
