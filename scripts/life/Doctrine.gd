extends "res://scripts/life/LifeService.gd"

const SCHEMA = preload("res://scripts/life/DoctrineSchema.gd")
const ROLES := {"spokesperson":"Sözcü","steward":"Bağış sorumlusu","teacher":"Öğretici"}

func data() -> Dictionary:
	var root: Dictionary = life.powers.data()
	if not root.has("doctrine"): root.doctrine = SCHEMA.defaults()
	return root.doctrine

func allowed() -> bool: return game.cult_created and not busy()

func buy_wine(identifier: int) -> Dictionary:
	var person=npc(identifier)
	if identifier!=8 or busy() or life.visits.active_id!="karakuyu.inn" or not nearby(person) or not life.chapter.access("karakuyu.inn").ok: return result(false,"Açık handa Emre'nin yanına gel.")
	if game.coins<3: return result(false,"3 altın gerekiyor.")
	if life.economy.count("food.wine")>=1000000: return result(false,"Envanter dolu.")
	game.coins-=3
	person.data.money=int(person.data.get("money",0))+3
	game.omens.rules.set_amount("food.wine",life.economy.count("food.wine")+1)
	return result(true,"Şarap çantana eklendi; tüketim kurallarına dikkat et.")

func rule(title: String, kind: String, enabled: bool, start: int = 21, finish: int = 6, identifier: String = "", item_filter: String = "") -> Dictionary:
	if not allowed(): return result(false,"Önce topluluğunu kur; devam eden işini bitir.")
	if not life.faith_books.can_revise_rule(identifier): return result(false,"Kutsal kitap baskı arşivi dolu; önceki baskı korunuyor.")
	title = title.strip_edges()
	if title.length()<3 or title.length()>80 or kind not in SCHEMA.KINDS or start<0 or start>23 or finish<0 or finish>23 or (kind in ["curfew","fasting"] and start==finish): return result(false,"Başlık 3–80 karakter; saatler farklı ve 0–23 arasında olmalı.")
	if not SCHEMA.filter_valid(kind,item_filter): return result(false,"Bu kural için geçerli bir eşya seç.")
	if identifier.is_empty():
		if data().rules.size()>=24: return result(false,"En fazla 24 kural eklenebilir.")
		data().serial += 1
		identifier = "rule_"+str(data().serial)
		while data().rules.has(identifier):
			data().serial+=1
			identifier="rule_"+str(data().serial)
	elif not data().rules.has(identifier): return result(false,"Kural bulunamadı.")
	var old: Dictionary = data().rules.get(identifier,{})
	if not old.is_empty() and old.title==title and old.kind==kind and old.enabled==enabled and old.start==start and old.finish==finish and old.get("item_filter","")==item_filter: return result(false,"Kural değişmedi.")
	data().rules[identifier] = {"title":title,"kind":kind,"enabled":enabled,"start":start,"finish":finish,"item_filter":item_filter,"exceptions":old.get("exceptions",{}),"revision":int(old.get("revision",0))+1}
	life.faith_books.revised_rule(identifier)
	life.history.record("rule:"+identifier+":"+str(data().rules[identifier].revision),"Öğreti değişti",title+(" · yürürlükte" if enabled else " · kaldırıldı"),"belief")
	if not old.is_empty():
		var witness_ids: Array=[]
		for witness in witnesses(): witness_ids.append(str(witness.data.uid))
		life.consequences.observe("doctrine_rule","player","rule:"+identifier+":"+str(data().rules[identifier].revision),{"previous":str(old.title),"title":title,"witnesses":witness_ids})
	if not old.is_empty(): log_entry("Önceki ilan: "+str(old.title)+(" · yürürlükte" if old.enabled else " · kaldırılmış")+(" · %02d:00–%02d:00" % [old.start,old.finish] if old.kind in ["curfew","fasting"] else "")+filter_caption(str(old.get("item_filter",""))))
	log_entry("Kural ilanı: "+title+(" · yürürlükte" if enabled else " · kaldırıldı")+(" · %02d:00–%02d:00" % [start,finish] if kind in ["curfew","fasting"] else "")+filter_caption(item_filter))
	return result(true,"Kural yayımlandı; önceki ilanlar günlüğe korundu.")

func filter_caption(item_id: String) -> String:
	if item_id.is_empty(): return ""
	return " · "+str(catalog.entries.get(item_id,{}).get("name",item_id))

func log_entry(message: String) -> void:
	data().history.append({"at":state.now(),"text":message})
	if data().history.size()>100: data().history.pop_front()

func exception(identifier: String, person_id: int, reason: String) -> Dictionary:
	var person = npc(person_id)
	if not allowed() or not data().rules.has(identifier) or person==null or not known(person): return result(false,"Bilinen kişi ve geçerli kural seç.")
	if not life.faith_books.can_revise_rule(identifier): return result(false,"Kutsal kitap baskı arşivi dolu.")
	reason = reason.strip_edges()
	if reason.length()<3 or reason.length()>120: return result(false,"İstisna gerekçesi 3–120 karakter olmalı.")
	if data().rules[identifier].exceptions.size()>=100 and not data().rules[identifier].exceptions.has(str(person.data.uid)): return result(false,"İstisna kaydı dolu.")
	data().rules[identifier].exceptions[str(person.data.uid)] = reason
	life.faith_books.revised_rule(identifier)
	var witness_ids: Array=[]
	for witness in witnesses():
		if witness!=person: witness_ids.append(str(witness.data.uid))
	life.consequences.observe("doctrine_exception",str(person.data.uid),"exception:"+identifier+":"+str(person.data.uid)+":"+str(state.now()),{"rule_kind":data().rules[identifier].kind,"reason":reason,"witnesses":witness_ids})
	log_entry("İstisna · "+str(person.data.name)+": "+reason)
	return result(true,"Gerekçeli istisna kaydedildi.")

func revoke_exception(identifier: String, uid: String) -> Dictionary:
	if not allowed() or not data().rules.has(identifier) or not data().rules[identifier].exceptions.has(uid): return result(false,"İstisna bulunamadı.")
	if not life.faith_books.can_revise_rule(identifier): return result(false,"Kutsal kitap baskı arşivi dolu.")
	data().rules[identifier].exceptions.erase(uid)
	life.faith_books.revised_rule(identifier)
	log_entry("Kişiye tanınmış istisna kaldırıldı.")
	return result(true,"İstisna kaldırıldı.")

func night(rule_data: Dictionary, hour: int) -> bool:
	return (hour>=int(rule_data.start) or hour<int(rule_data.finish)) if rule_data.start>rule_data.finish else (hour>=int(rule_data.start) and hour<int(rule_data.finish))

func active_rule(kind: String, uid: String, item_id: String = "") -> String:
	for identifier in data().rules:
		var item: Dictionary = data().rules[identifier]
		if uid!="player" and not life.faith_books.rule_owner(identifier).is_empty() and not life.faith_books.follows(uid,identifier): continue
		if life.faith_books.data().members.has(uid) and life.faith_books.rule_owner(identifier).is_empty():
			var follower := false
			for person in game.villagers:
				if str(person.data.uid)==uid:
					follower = bool(person.data.get("follower",false))
					break
			if not follower: continue
		if item.kind==kind and item.enabled and not item.exceptions.has(uid) and (kind not in ["curfew","fasting"] or night(item,int(game.minute/60)%24)) and (str(item.get("item_filter","")).is_empty() or item.get("item_filter")==item_id): return identifier
	return ""

func route(person) -> bool:
	var rule_id := active_rule("curfew",str(person.data.uid))
	var member: bool = life.faith_books.follows(str(person.data.uid),rule_id)
	if (not person.data.get("follower",false) and not member) or rule_id.is_empty(): return false
	if not member and int(person.data.get("loyalty",0))<45: return false
	person.go_to(Vector2(float(person.data.home_x),float(person.data.home_y)),"home")
	return true

func witnesses(subject = null) -> Array:
	var found: Array = []
	# Journey renders a different location; village nodes retain stale gate positions.
	if life.journey.data().active: return found
	if subject!=null and game.inside_home:
		var entries:Array=[]
		if life.visits.active_id=="karakuyu.inn": entries=life.chapter.room_people()
		elif life.visits.active_id.is_empty():
			for guest in life.gatherings.guests():
				var actor=npc(int(guest.id))
				if actor!=null: entries.append({"person":actor,"position":Vector2(float(guest.x),float(guest.y))})
		var origin:=Vector2(-10000,-10000)
		for entry in entries:
			if entry.person==subject: origin=entry.position
		for entry in entries:
			if entry.person!=subject and not entry.person.data.get("dead",false) and origin.distance_to(entry.position)<110: found.append(entry.person)
		return found
	for person in game.villagers:
		if person==subject or person.data.get("dead",false): continue
		if subject==null:
			if game.inside_home:
				if nearby(person): found.append(person)
			elif person.visible and person.position.distance_to(game.player.position)<=80 and preload("res://scripts/life/InteractionResolver.gd").clear_path(game,person.position): found.append(person)
		elif not game.inside_home and person.visible and subject.visible and person.position.distance_to(subject.position)<110:
			var ray := PhysicsRayQueryParameters2D.create(subject.position,person.position,2)
			if game.get_world_2d().direct_space_state.intersect_ray(ray).is_empty(): found.append(person)
	return found

# Called only by successful gameplay actions; custom prose never becomes executable policy.
func event(action: String, subject = null, item_id: String = "") -> bool:
	match action:
		"consume":
			if item_id=="food.wine": return violation("alcohol",subject,item_id)
			if float(catalog.entries.get(item_id,{}).get("nutrition",{}).get("hunger",0))>0: return violation("fasting",subject,item_id)
		"hit": return violation("violence",subject)
		"steal": return violation("theft",subject,item_id)
	return false

func violation(kind: String, subject = null, item_id: String = "") -> bool:
	if kind not in ["alcohol","curfew","violence","theft","fasting"]: return false
	var uid := "player" if subject==null else str(subject.data.uid)
	if subject!=null and not subject.data.get("follower",false) and not life.faith_books.data().members.has(uid): return false
	var identifier := active_rule(kind,uid,item_id)
	if identifier.is_empty(): return false
	var observers := witnesses(subject)
	if observers.is_empty(): return false
	var key := "%s:%s:%d:%d" % [identifier,uid,int(state.now()/1440),int(data().rules[identifier].revision)]
	if data().seen.has(key): return false
	data().seen[key] = int(state.now())
	trim_seen()
	var name: String = "Lider" if subject==null else str(subject.data.name)
	var note: String = name+" kurala uymadı: "+str(data().rules[identifier].title)
	for observer in observers:
		life.community.remember(observer.data,"violation:"+key,note,-3 if subject==null else 0)
		trace(note,"witness",str(observer.data.uid),uid)
	log_entry(note)
	return true

func trim_seen() -> void:
	while data().seen.size()>256: data().seen.erase(data().seen.keys()[0])

func trace(message: String, kind: String, listener: String, source: String) -> void:
	data().rumors.append({"text":message.left(500),"kind":kind,"listener":listener,"source":source,"at":state.now()})
	if data().rumors.size()>100: data().rumors.pop_front()

func spread_between(speaker, listener) -> void:
	if speaker==null or listener==null: return
	var records: Array = data().rumors.duplicate()
	records.reverse()
	for record in records:
		if record.listener!=str(speaker.data.uid): continue
		var key := "rumor:"+str(listener.data.uid)+":"+str(record.text).sha256_text().substr(0,12)
		if data().seen.has(key): return
		data().seen[key]=int(state.now())
		trim_seen()
		var wording: String = ("Kesin değil; "+str(record.text).trim_prefix("Kesin değil; ")).left(500) if int(listener.data.id)%2==0 else str(record.text)
		trace(wording,"hearsay",str(listener.data.uid),str(speaker.data.uid))
		life.community.remember(listener.data,key,"Duyduğum söylenti: "+wording,0)
		return

func after_sermon(attendees: Array) -> void:
	for person in attendees:
		cap_map("questions",str(person.data.uid))
		var kind := "question" if int(person.data.get("doubt",0))>35 else ("misread" if int(person.data.id)%3==0 else "support")
		var lines := {"question":"Söylediklerini hangi davranışınla göstereceksin?","misread":"Yardım yalnız bize inananlara mı yapılmalı?","support":"Bu sözleri günlük hayatımda nasıl uygulayayım?"}
		data().questions[str(person.data.uid)]={"kind":kind,"text":lines[kind],"at":state.now(),"answered":false}
		life.community.remember(person.data,"sermon-question:"+str(game.sermon_count),lines[kind],0)
		trace("Vaazda söylediklerini bizzat dinledim.","witness",str(person.data.uid),"player")
	log_entry("Vaaz sonrası "+str(attendees.size())+" dinleyiciyle konuşulabilir.")

func answer(person_id: int, choice: String) -> Dictionary:
	var person = npc(person_id)
	if not nearby(person) or not known(person) or busy(): return result(false,"Konuşmak için tanıdığın kişiye yaklaş.")
	var question: Dictionary = data().questions.get(str(person.data.uid),{})
	if question.is_empty() or question.answered or choice not in ["honest","evade"]: return result(false,"Yanıt bekleyen soru yok.")
	question.answered = true
	var public := witnesses(person).size()>0
	life.community.remember(person.data,"answer:"+str(question.at),"Açıklamasını dinledim: "+("sorumluluk aldı." if choice=="honest" else "konuyu geçiştirdi."),2 if choice=="honest" else -3)
	person.data.doubt=clampi(int(person.data.get("doubt",0))+(-2 if choice=="honest" else 4),0,100)
	if public and choice=="evade": game.suspicion=mini(100,game.suspicion+1)
	return result(true,"Açıklamanı dinledi."+(" Çevredeki kişiler de konuşmaya tanık oldu." if public else " Baş başa konuştunuz."))

func crisis(key: String, caption: String) -> void:
	if life.powers.data().cooldowns.has("crisis_seen:"+key): return
	life.powers.data().cooldowns["crisis_seen:"+key]=state.now()
	data().seen["crisis:"+key]=int(state.now())
	trim_seen()
	for person in game.villagers:
		if not person.data.get("follower",false) or person.data.get("dead",false): continue
		cap_map("questions",str(person.data.uid))
		data().questions[str(person.data.uid)]={"kind":"crisis","text":caption,"at":state.now(),"answered":false}
		life.community.remember(person.data,"crisis:"+key,caption,0)

func assign(person_id: int, role: String) -> Dictionary:
	var person=npc(person_id)
	if not allowed() or not nearby(person) or not known(person) or not ROLES.has(role): return result(false,"Bilinen müride yüz yüze görev ver.")
	var outcome: Dictionary = life.community.assign(person_id,role)
	if not outcome.ok: return outcome
	cap_map("delegates",str(person.data.uid))
	data().delegates[str(person.data.uid)]={"role":role,"influence":0,"last_day":int(state.now()/1440),"report":"Görevlendirildi."}
	return result(true,ROLES[role]+" görevine atandı.")

func archive_book(book_id: int) -> Dictionary:
	if not allowed(): return result(false,"Önce topluluğunu kur.")
	var index: int = game._v07_book_index(book_id)
	if index<0: return result(false,"Önce kitap menüsünde eserini tamamla.")
	var key := str(book_id)
	if data().editions.has(key): return result(false,"Bu eser zaten öğreti arşivinde.")
	if data().editions.size()>=256: return result(false,"Öğreti arşivi dolu.")
	data().editions[key]={"title":str(game.books[index].title),"pages":game.books[index].pages.duplicate(),"rules":data().rules.duplicate(true),"at":state.now()}
	life.history.record("book:"+key,"Öğreti arşivlendi",str(game.books[index].title),"book")
	return result(true,"Öğreti nüshası arşivlendi. Kopyalama ve dağıtım için mevcut kitap menüsünü kullan.")

func contradictions() -> Array:
	var found: Array=[]
	for edition in data().editions.values():
		for key in edition.rules:
			if not data().rules.has(key): continue
			var previous:Dictionary=edition.rules[key]
			var current:Dictionary=data().rules[key]
			if previous.enabled!=current.enabled or previous.kind!=current.kind or previous.start!=current.start or previous.finish!=current.finish or previous.get("item_filter","")!=current.get("item_filter",""): found.append(str(edition.title)+": «"+str(previous.title)+"» kuralı artık farklı.")
	return found

func sacred(meeting: Dictionary, identifier: String) -> void:
	if meeting.get("cancel_reason","")!="" or meeting.get("attendee_ids",[]).is_empty() or not meeting.get("leader_present",false): return
	var key := str(meeting.get("region",state.data.region_id))+":"+str(meeting.get("venue","square"))
	cap_map("sites",key)
	if data().seen.has("sacred:"+identifier): return
	data().seen["sacred:"+identifier]=int(state.now())
	trim_seen()
	var venue_name:String="Köy meydanı" if meeting.get("venue")=="square" else str(state.data.properties.get(meeting.get("venue",""),{}).get("name","İbadet mekânı"))
	var site: Dictionary = data().sites.get(key,{"name":venue_name,"meaning":0,"events":[]})
	site.meaning=mini(100,int(site.meaning)+mini(5,meeting.attendee_ids.size()))
	site.events.append({"at":state.now(),"text":"Birlikte ibadet / sohbet", "witnesses":meeting.attendee_ids.duplicate()})
	if site.events.size()>20: site.events.pop_front()
	data().sites[key]=site

func set_greeting(text: String) -> Dictionary:
	text=text.strip_edges()
	if not allowed() or text.length()<3 or text.length()>60: return result(false,"Selam 3–60 karakter olmalı; önce topluluğunu kur.")
	data().greeting=text
	return result(true,"Topluluk selamı kaydedildi.")

func cap_map(field: String, key: String) -> void:
	if not data()[field].has(key) and data()[field].size()>=256: data()[field].erase(data()[field].keys()[0])

func site_bonus(region: String, venue: String) -> int:
	return mini(10,int(data().sites.get(region+":"+venue,{}).get("meaning",0))/10)

func conceal(person_id: int, hidden: bool) -> Dictionary:
	var person=npc(person_id)
	if not nearby(person) or not known(person) or not person.data.get("follower",false) or busy(): return result(false,"Müritle yüz yüze konuş.")
	person.data.uniform_mode="hidden" if hidden else "daily"
	return result(true,"Aidiyet işaretini gizleyecek." if hidden else "Aidiyet işaretini açıkça taşıyacak.")

func tick() -> void:
	if game.game_over or busy(): return
	if not game.inside_home: violation("curfew")
	for person in game.villagers:
		if not person.data.get("inside",false) and person.visible: violation("curfew",person)
	var prophecy: Dictionary=game.omens.prophecy
	if prophecy.get("status")=="explanation": crisis("prophecy:"+str(prophecy.id),"Kehanet gerçekleşmedi. Bunu nasıl açıklıyorsun?")
	for key in life.powers.data().deaths:
		var death: Dictionary=life.powers.data().deaths[key]
		if str(death.get("region",""))==state.data.region_id: crisis("death:"+key,"Köydeki kayıptan sonra inancımı sorguluyorum.")

func advance(now: float) -> void:
	var today:=int(now/1440)
	for uid in data().delegates:
		var entry: Dictionary=data().delegates[uid]
		if int(entry.last_day)>=today: continue
		entry.last_day=today
		var person=null
		for candidate in game.villagers:
			if str(candidate.data.uid)==uid: person=candidate
		if person==null or person.data.get("dead",false) or not person.data.get("follower",false) or person.data.get("community_role","")!=entry.role or life.operations.reserved(uid): continue
		var willingness: Dictionary = life.duty_consent.evaluate(person.data,str(entry.role))
		if not willingness.ok:
			entry.report=str(willingness.reason)
			continue
		var success:=int(person.data.get("loyalty",0))>=45
		entry.influence=mini(100,int(entry.influence)+(1 if success else 0))
		entry.report="Bugün güven kazanamadı; sadakat düşük."
		if not success: continue
		if entry.role=="spokesperson":
			entry.report="Öğretiyi anlattı; kendi nüfuzu da büyüdü."
			life.community.spread(str(person.data.name)+" topluluğun öğretisini anlatıyor.")
		elif entry.role=="teacher":
			entry.report="Öğretiye hazır bir öğrenci bulamadı."
			if not person.data.has("education"): person.data.education={}
			person.data.education.doctrine=mini(100,int(person.data.education.get("doctrine",0))+1)
			for learner in game.villagers:
				if learner==person or not learner.data.get("follower",false) or learner.data.get("dead",false) or int(learner.data.get("age",26))<15 or life.operations.reserved(str(learner.data.uid)): continue
				if not learner.data.has("education"): learner.data.education={}
				learner.data.education.doctrine=mini(100,int(learner.data.education.get("doctrine",0))+1)
				entry.report=str(learner.data.name)+" ile öğretinin ilkelerini çalıştı."
				break
		else:
			entry.report="Bağış kaydı tuttu; karşılıksız altın üretilmedi."
			for donor in game.villagers:
				if donor==person or not donor.data.get("follower",false) or donor.data.get("dead",false) or int(donor.data.get("money",0))<5 or int(donor.data.get("loyalty",0))<65: continue
				donor.data.money-=1
				game.coins+=1
				entry.report="Bir müridin gönüllü 1 altın bağışını teslim etti."
				break
