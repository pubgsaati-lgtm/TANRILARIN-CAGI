extends "res://scripts/life/LifeService.gd"
var topics: Dictionary = {}
const QUESTIONS=preload("res://scripts/life/ConversationQuestions.gd")
var question_variants: Dictionary = {}
var social=preload("res://scripts/life/LodgeSocial.gd").new()
var departure_head := ""
var departure_pause := 0.0
var clock := 0.0
var speech_seconds := 0.0
func player_speaking() -> bool:
	if not data().active or data().venue!=life.home_id: return false
	return speech_seconds>0 or (life.voice.player!=null and life.voice.player.playing)
func animate_speech(text: String) -> void:
	social.clear_speaker()
	speech_seconds=clampf(text.length()/14.0,2.0,32.0)
signal changed
func setup(system) -> void:
	super.setup(system)
	social.setup(self)
	var bank=JSON.parse_string(FileAccess.get_file_as_string("res://content/living/conversation_questions.json"))
	if bank is Dictionary: question_variants=bank
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://content/living/live_conversation.json"))
	if parsed is Dictionary:
		for topic in parsed.get("topics",[]):
			if topic is Dictionary and topic.get("id") is String and topic.get("answers") is Array: topics[topic.id] = topic
	topics["faith"] = {"id":"faith","name":"Dinî sohbet · kaynaklı sorular"}
func data() -> Dictionary:
	var root: Dictionary = life.community.data()
	if not root.has("conversation"): root.conversation = {"active":false,"venue":"","topic":"mercy","book":"","log":[],"asked":{},"resolved":{},"pending":{},"present":[],"serial":0}
	if not root.conversation.has("resolved"): root.conversation.resolved = {}
	for key in ["events","last_summary","joined","left","recalled"]:
		if not root.conversation.has(key): root.conversation[key] = []
	for key in ["arrived","departures"]:
		if not root.conversation.has(key): root.conversation[key] = {}
	if not root.conversation.has("page"): root.conversation.page = 0
	if not root.conversation.has("last_spoke"): root.conversation.last_spoke = state.now()
	return root.conversation
func book_options() -> Dictionary:
	var options := {}
	for id in life.faith_books.data().books:
		var book: Dictionary = life.faith_books.data().books[id]
		if book.kind in ["sacred","religious"] and game.cult_created: options[id] = str(book.title)
	return options
func add_line(who: String, text: String) -> void:
	data().log.append({"who":who,"text":text.substr(0,650),"at":state.now()})
	while data().log.size()>80: data().log.pop_front()
	changed.emit()
func audience() -> Array:
	var found: Array = []
	if not game.inside_home or life.home_id!=data().venue: return found
	for guest in game.v07_home.guest_frame:
		var id: int = int(guest.get("id",-1))
		var person = npc(id)
		if life.lodge.private_id>=0 and id!=life.lodge.private_id: continue
		if person==null or person.data.get("dead",false) or guest.get("leaving_worship",false) or id in data().left: continue
		if not game.v07_home.guest_positions.has(str(id)): continue
		var settings: Dictionary = life.community.data().settings
		if int(data().serial)>0 and not life.broadcast_network.hears(person,state.data.properties.get(life.home_id,{}),str(settings.mode),int(settings.volume)): continue
		if not found.has(id): found.append(id)
	return found
func start() -> Dictionary:
	if not game.inside_home or not life.gatherings.venue_valid(life.home_id) or busy(): return result(false,"Sohbet için izinli bir iç mekâna gir.")
	if data().active and data().venue==life.home_id: return result(true)
	if data().venue!=life.home_id: advance_departures()
	data().last_spoke = state.now()
	clock = 0
	data().active = true
	data().serial = 0
	data().venue = life.home_id
	data().events = []
	data().recalled = []
	data().joined = []
	data().left = []
	data().arrived = {}
	data().present = []
	data().pending = {}
	add_line("Sohbet","Sohbet açıldı. Yalnız burada bulunanlar soru sorabilir.")
	return result(true)
func set_topic(id: String, book_id: String = "") -> Dictionary:
	if id=="own":
		if not book_options().has(book_id): return result(false,"Önce kendi kutsal kitabını yayımla.")
	elif not topics.has(id): return result(false,"Konu bulunamadı.")
	social.reset()
	data().topic = id
	data().book = book_id
	data().page = 0
	data().pending = {}
	changed.emit()
	return result(true)
func excerpt() -> String:
	if data().topic=="faith":
		if life.faith_books.sources.is_empty(): return ""
		var source: Dictionary = life.faith_books.sources.values()[0]
		return str(source.reference)+": "+str(source.excerpt)+" "+str(source.summary)
	if data().topic=="own":
		var book: Dictionary = life.faith_books.data().books.get(data().book,{})
		return str(book.get("pages",[""])[clampi(int(data().page),0,book.get("pages",[]).size()-1)]).substr(0,450) if not book.get("pages",[]).is_empty() else ""
	return str(topics.get(data().topic,{}).get("text",""))
func send(text: String, mode: String, volume: int) -> Dictionary:
	var demo=game.get_node_or_null("LodgeDanceDemo")
	if demo!=null:
		var command_result: Dictionary=demo.command(text)
		if not command_result.is_empty(): return command_result
	if text.strip_edges().length()<3 or text.length()>450: return result(false,"3–450 karakter yaz.")
	if life.voice.queue_full(): return result(false,"Ses kuyruğu dolu; konuşmanın bitmesini bekle veya sesi durdur.")
	var opened := start()
	if not opened.ok: return opened
	if data().topic=="own" and not book_options().has(data().book): return result(false,"Kendi öğretin için yayımlanmış kutsal kitap gerekli.")
	if life.lodge.private_id>=0 and mode!="normal": return result(false,"Özel görüşmede normal ses kullan; dışarı yayın yapılmaz.")
	var outcome: Dictionary = result(true) if life.lodge.private_id>=0 else life.gatherings.broadcast(text,mode,volume)
	if life.lodge.private_id>=0:
		life.voice.configure("normal",volume)
		life.voice.speak(text)
	if not outcome.ok: return outcome
	if data().topic not in ["own","faith"] and data().pending.is_empty():
		var detected=QUESTIONS.detect(text,str(data().topic))
		if detected!=str(data().topic): social.reset()
		data().topic=detected
	data().serial = int(data().serial)+1
	add_line("Sen",text)
	animate_speech(text)
	data().last_spoke = state.now()
	social.react_to_topic()
	changed.emit()
	return result(true,"Söyledin. Söz isteyenler arasından birini seç.")
func question_for(person) -> Dictionary:
	var base=base_question(person)
	if base.is_empty(): return {}
	var prefix=str(game.day)+":"+str(person.data.uid)+":"+str(base.id)
	for receipt in data().asked:
		if str(receipt)==prefix or str(receipt).begins_with(prefix+":"): return {}
	return QUESTIONS.choose(base,person.data,data().asked,question_variants)
func base_question(person) -> Dictionary:
	var followup: Dictionary=life.lodge.habits.followup(person)
	if not followup.is_empty(): return followup
	var topic: Dictionary = topics.get(data().topic,{})
	var level: int = int(person.data.get("education",{}).get("faith",0))
	if data().topic=="faith":
		var questions: Array = life.faith_books.questions.values()
		if questions.is_empty(): return {}
		var q: Dictionary = questions[posmod(int(person.data.id)+int(level/25),questions.size())]
		var source: Dictionary = life.faith_books.sources[q.source_id]
		return {"id":"faith:"+str(q.id),"question":str(q.followup) if level>=60 else str(q.question),"answers":[{"text":str(q.correct)+" ("+str(source.reference)+")","trust":2,"interest":2,"doubt":-1,"reply":"Kaynağı inceleyip üzerinde düşüneceğim."},{"text":str(q.contradiction),"trust":-3 if level>=20 else -1,"interest":-2,"doubt":3,"reply":"Bu yorum kaynakla çelişiyor; ikna olmadım." if level>=20 else "Bunu başka birine de soracağım."}]}
	if data().topic=="own":
		if not book_options().has(data().book): return {}
		return {"id":"own:"+data().book,"question":"Kitabındaki bu söz günlük hayatımızda neyi değiştiriyor?" if level<40 else "Bu yorumunu kitabının hangi bölümüne dayandırıyorsun?","answers":[{"text":"Kitabımdan okuyup yorumumu açıklayayım: "+excerpt().substr(0,170),"trust":2,"interest":2,"doubt":-1,"reply":"Sözünle kitabını karşılaştırıp düşüneceğim."},{"text":"Kitabı sorgulama; sadece kabul et.","trust":-3,"interest":-3,"doubt":3,"reply":"Soruma cevap alamadım; öğretinden uzaklaşıyorum."}]}
	if topic.is_empty(): return {}
	var need: String = str(topic.need)
	var needs: Dictionary = life.requests.describe(int(person.data.id))
	if need=="health" and not needs.get("health",false): return {}
	if need=="money" and int(needs.get("money",0))<=0: return {}
	if need=="food" and int(needs.get("food",0))<25: return {}
	return topic
func waiting() -> Array:
	var demo=game.get_node_or_null("LodgeDanceDemo")
	if demo!=null and demo.dancing: return []
	var result_list: Array = []
	if not data().active or int(data().serial)==0: return result_list
	for id in audience():
		var person = npc(id)
		var topic := question_for(person)
		if topic.is_empty(): continue
		var key := str(game.day)+":"+str(person.data.uid)+":"+str(topic.id)
		if not data().asked.has(key): result_list.append(id)
	return result_list.slice(0,3)
func ask_next() -> void:
	if not waiting().is_empty(): give_floor(int(waiting()[0]))
func give_floor(id: int, private_followup: bool = false) -> Dictionary:
	if not data().pending.is_empty(): return result(false,"Önce söz verdiğin kişinin sorusunu cevapla veya sözünü bitir.")
	if id not in waiting() and not (private_followup and id==life.lodge.private_id and id in audience()): return result(false,"Bu kişi şu anda söz beklemiyor.")
	var person = npc(id)
	var topic := question_for(person)
	if topic.is_empty(): return result(false,"Bu kişinin konuya uygun sorusu kalmadı.")
	var key := str(game.day)+":"+str(person.data.uid)+":"+str(topic.id)
	data().asked[key] = true
	var listeners: Array=[]
	for listener_id in audience():
		var listener=npc(int(listener_id))
		if listener!=null: listeners.append(str(listener.data.uid))
	QUESTIONS.remember_heard(data().asked,listeners,str(topic.id))
	while data().asked.size()>512: data().asked.erase(data().asked.keys()[0])
	data().last_spoke = state.now()
	data().pending = {"npc":id,"key":key,"topic":topic.duplicate(true)}
	if not known(person):
		state.data.known_people[str(person.data.uid)] = true
		add_line(str(person.data.name),"Ben "+str(person.data.name)+". Bir şey sormak istiyorum.")
	var memory: String = recall_once(person.data) if str(topic.get("need","")) in ["money","health","food"] else ""
	if not memory.is_empty(): add_line(str(person.data.name),memory)
	add_line(str(person.data.name),str(topic.question))
	speech_seconds=0
	life.voice.stop()
	social.say(id,str(topic.question))
	record("question",str(person.data.name)+": "+str(topic.question))
	return result(true,"Söz sırası "+str(person.data.name)+" kişisinde.")
func finish_turn() -> void:
	social.clear_speaker()
	data().pending = {}
	changed.emit()
func record(kind: String, text: String) -> void:
	data().events.append({"kind":kind,"text":text,"at":state.now()})
	while data().events.size()>100: data().events.pop_front()
	changed.emit()
func summary() -> Array:
	return data().events if data().active else data().last_summary
func select_page(page: int) -> Dictionary:
	var book: Dictionary = life.faith_books.data().books.get(data().book,{})
	if data().topic!="own" or page<0 or page>=book.get("pages",[]).size(): return result(false,"Geçerli kitap sayfası seç.")
	data().page = page
	data().pending = {}
	return result(true,"Sayfa %d seçildi." % (page+1))
func answer(index: int) -> Dictionary:
	var pending: Dictionary = data().pending
	if pending.is_empty() or int(pending.npc) not in audience(): return result(false,"Soruyu soran kişi artık burada değil.")
	var person = npc(int(pending.npc))
	if base_question(person).is_empty():
		data().pending = {}
		return result(false,"Kişinin ihtiyacı veya konu değişti; soruyu yeniden değerlendirelim.")
	var options: Array = pending.topic.answers
	if index<0 or index>=options.size(): return result(false,"Geçerli cevap seç.")
	var answer: Dictionary = options[index].duplicate(true)
	# Good words earn at most one trust point per person per day.
	var trust_receipt="chat_trust:"+str(game.day)+":"+str(person.data.uid)
	if int(answer.trust)>0:
		answer.trust=0 if data().resolved.has(trust_receipt) else 1
	var key: String = str(pending.key)
	var receipt := "chat:"+key
	if data().resolved.has(receipt): return result(false,"Bu cevap zaten işlendi.")
	data().resolved[receipt] = true
	if int(answer.trust)>0: data().resolved[trust_receipt]=true
	while data().resolved.size()>512: data().resolved.erase(data().resolved.keys()[0])
	life.community.remember(person.data,receipt,str(answer.reply),int(answer.trust))
	person.data.interest = clampi(int(person.data.get("interest",0))+int(answer.interest),0,100)
	person.data.doubt = clampi(int(person.data.get("doubt",0))+int(answer.doubt),0,100)
	if person.data.get("follower",false): person.data.loyalty = clampi(int(person.data.get("loyalty",0))+int(answer.interest),0,100)
	var member: Dictionary = life.faith_books.data().members.get(str(person.data.uid),{})
	if data().topic=="own" and member.get("book","")==data().book: member.conviction = clampi(int(member.get("conviction",50))+int(answer.interest),0,100)
	var needs_followup: bool = str(pending.topic.get("need","")) in ["money","food","health"] and int(answer.trust)>=0 and life.conversation_care.continue_need(int(person.data.id))
	if not needs_followup: data().pending = {}
	add_line("Sen",str(answer.text))
	animate_speech(str(answer.text))
	data().last_spoke = state.now()
	var reaction: String = str(answer.reply)
	if int(answer.trust)>0:
		if int(person.data.get("doubt",0))>=60: reaction += " Yine de hemen ikna olduğumu sanma; seni gözlemleyeceğim."
		elif int(person.data.get("trust",0))>=65: reaction += " Sana eskisinden daha rahat danışabiliyorum."
	else:
		if life.personality.reluctant(person.data): reaction += " Daha önceki sözün de aklımda."
	if needs_followup:
		reaction += (" O zaman kesin bir söz vermeden önce ayrıntısını konuşalım." if index==2 else " İhtiyacımı şimdi konuşabilir miyiz? Yardım edeceksen ne zaman olacağını da bilmek isterim.")
	social.enqueue(int(person.data.id),reaction)
	if int(answer.trust)>0 and int(person.data.get("doubt",0))<60:
		game.v07_home.react_guest(int(person.data.id),"clap" if int(person.data.get("trust",0))>=80 else "nod")
	elif int(answer.trust)<0: game.v07_home.react_guest(int(person.data.id),"disappointed")
	life.lodge.habits.response(int(person.data.id),int(answer.trust),str(answer.text))
	if int(answer.trust)!=0: life.visit_reputation.record(person.data,"listened" if int(answer.trust)>0 else "dismissed")
	record("answer",str(person.data.name)+": güven %+d, öğretiye ilgi %+d · %s" % [int(answer.trust),int(answer.interest),reaction])
	life.voice.speak(str(answer.text))
	return result(true,"İhtiyaç görüşmesi açık; ayrıntısını sorabilir veya söz sırasını bitirebilirsin." if needs_followup else "Cevabını verdin. Devam etmek için başka birine söz verebilirsin.")
func end() -> void:
	social.reset()
	speech_seconds=0
	var local_room: bool=game.inside_home and life.home_id==data().venue
	if data().active and local_room:
		for id in audience(): leave(id,"Sohbet için teşekkür ederim; müsaadenle.")
	life.lodge.close_private()
	life.broadcast_equipment.moving = ""
	if data().active: add_line("Sohbet","Sohbet sona erdi.")
	data().last_summary = data().events.duplicate(true)
	data().active = false
	data().pending = {}
	var broadcast: Dictionary = life.community.data().broadcast
	if not broadcast.is_empty() and broadcast.get("venue","")==data().venue:
		life.messages.cancel(str(broadcast.get("meeting","")))
		broadcast.clear()
	# release() cancels the reservation, but the visible interior exit still owns
	# the actor until they physically reach the doorway.
	for key in data().departures:
		var person=npc(int(key))
		if person!=null and local_room:
			person.visible=false
			person.data.gathering_venue=data().venue
	if not local_room: advance_departures()
	life.voice.stop()
	changed.emit()
func tick(delta: float) -> void:
	departure_pause=maxf(0,departure_pause-delta)
	if not data().departures.is_empty():
		var first=str(data().departures.keys()[0])
		if first!=departure_head:
			departure_head=first
			departure_pause=1.8
			var person=npc(int(first))
			if person!=null and game.inside_home and life.home_id==data().venue:
				pass # Departure is reported as a system event, not an unsolicited speech.
	else: departure_head=""
	speech_seconds=maxf(0,speech_seconds-delta)
	social.tick(delta)
	advance_departures()
	if not data().active: return
	if not game.inside_home or life.home_id!=data().venue or game.game_over or game.conflict.active(): end(); return
	var demo=game.get_node_or_null("LodgeDanceDemo")
	if demo!=null and demo.dancing:
		data().last_spoke=state.now()
		return
	clock += delta
	if clock<5: return
	clock = 0
	advance_departures()
	evaluate_departures()
	var present := audience()
	for id in present:
		if id not in data().present:
			var name: String = str(npc(id).data.name) if known(npc(id)) else "Bir ziyaretçi"
			add_line("Sohbet",name+" sohbete katıldı.")
			life.lodge.habits.arrived(id)
			if life.lodge.is_lodge(): life.lodge.room().dirt=minf(100,float(life.lodge.room().dirt)+1)
			if id not in data().joined: data().joined.append(id)
			data().arrived[str(id)] = state.now()
			record("arrival",name+" dinlemeye geldi.")
	for id in data().present:
		if id not in present: add_line("Sohbet","Bir dinleyici ayrıldı.")
	data().present = present
	if not data().pending.is_empty() and data().pending.npc not in present: data().pending = {}; changed.emit()
	keep_alive(state.now())
	changed.emit()

func keep_alive(now: float) -> void:
	if not data().active or not game.inside_home or life.home_id!=data().venue: return
	var broadcast: Dictionary = life.community.data().broadcast
	if broadcast.is_empty() or broadcast.get("venue","")!=data().venue: return
	broadcast.until = now+60
	var meeting: Dictionary = state.data.meetings.get(broadcast.get("meeting",""),{})
	if not meeting.is_empty() and meeting.get("status","") in ["scheduled","gathering"]:
		meeting.duration = maxf(float(meeting.get("duration",60)),now-float(meeting.starts_at)+60)

func evaluate_departures() -> void:
	var broadcast: Dictionary = life.community.data().broadcast
	var meeting: Dictionary = state.data.meetings.get(broadcast.get("meeting",""),{})
	if meeting.is_empty(): return
	for id in meeting.get("attendee_ids",[]).duplicate():
		if id in data().left: continue
		var person = npc(int(id))
		if person==null: continue
		var elapsed: float = state.now()-float(data().arrived.get(str(id),state.now()))
		if elapsed<15: continue
		var reason := ""
		if int(person.data.get("life_hunger",0))>=85: reason = "Çok acıktım; yemek bulmam gerekiyor."
		elif int(person.data.get("interest",50))<25 and elapsed>=30: reason = "Bu konu ilgimi çekmedi; başka işlerim var."
		elif state.now()-float(data().last_spoke)>=(90 if life.lodge.habits.regular(person.data).mood=="pleased" else 45): reason = "Uzun süredir konuşma yok; sonra uğrarım."
		elif int(game.minute)>=23*60: reason = "Gece ilerledi; uyumaya gitmem gerekiyor."
		if not reason.is_empty(): leave(int(id),reason)
func leave(id: int, reason: String) -> void:
	if id in data().left: return
	life.lodge.habits.leaving(id)
	data().left.append(id)
	var meeting: Dictionary = state.data.meetings.get(life.community.data().broadcast.get("meeting",""),{})
	if not meeting.is_empty():
		meeting.attendee_ids.erase(id)
		meeting.notified_ids.erase(id)
		meeting.positions.erase(str(id))
		meeting.decisions[str(id)] = reason
	var at: Vector2 = game.v07_home.guest_positions.get(str(id),game.v07_home.ENTRY)
	data().departures[str(id)] = {"id":id,"x":game.v07_home.ENTRY.x,"y":game.v07_home.ENTRY.y,"from_x":at.x,"from_y":at.y,"seated":false,"can_sit":false,"leaving_worship":true}
	var person = npc(id)
	var name: String = str(person.data.name) if known(person) else "Bir ziyaretçi"
	add_line("Sohbet",name+" ayrılıyor: "+reason)
	record("departure",name+": "+reason)
	if not data().pending.is_empty() and data().pending.npc==id: finish_turn()
func advance_departures() -> void:
	for key in data().departures.keys():
		if game.inside_home and life.home_id==data().venue and (str(key)!=departure_head or departure_pause>0): return
		var at: Vector2 = game.v07_home.guest_positions.get(key,game.v07_home.ENTRY)
		var local_room: bool=game.inside_home and life.home_id==data().venue
		if local_room and at.distance_to(game.v07_home.ENTRY)>25: continue
		var person = npc(int(key))
		if person!=null:
			var meeting: Dictionary={"venue":data().venue,"region":state.data.region_id}
			var door: Vector2=life.gatherings.worship_door(meeting)
			var exit_point: Vector2=life.gatherings.worship_entry_approach(door)
			var free := false
			for offset in [Vector2.ZERO,Vector2(0,32),Vector2(-32,24),Vector2(32,24)]:
				var candidate: Vector2=exit_point+offset
				var cell:=Vector2i(int(candidate.x/32),int(candidate.y/32))
				if game.world.nav_grid!=null and (not game.world.nav_grid.is_in_boundsv(cell) or game.world.nav_grid.is_point_solid(cell)): continue
				if game.villagers.any(func(other): return other!=person and other.visible and not other.data.get("dead",false) and other.position.distance_to(candidate)<32): continue
				exit_point=candidate; free=true; break
			if not free: continue
			person.data.erase("gathering_venue")
			person.visible = not person.data.get("dead",false)
			person.position=exit_point
			life.gatherings.worship_send_to_meeting(person,str(state.data.region_id),int(key))
		data().departures.erase(key)
		return
func departure_guests() -> Array:
	if not game.inside_home or data().venue!=life.home_id: return []
	var found: Array=[]
	for key in data().departures:
		var guest: Dictionary=data().departures[key].duplicate(true)
		if str(key)!=departure_head or departure_pause>0:
			var at: Vector2=game.v07_home.guest_positions.get(str(key),Vector2(guest.from_x,guest.from_y))
			guest.x=at.x; guest.y=at.y
		found.append(guest)
	return found

func recall_once(profile: Dictionary) -> String:
	var uid=str(profile.uid)
	if uid in data().recalled: return ""
	var memory=life.conversation_care.recall(profile)
	if not memory.is_empty():
		data().recalled.append(uid)
		while data().recalled.size()>128: data().recalled.pop_front()
	return memory
