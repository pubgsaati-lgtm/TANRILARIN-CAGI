extends "res://scripts/life/LifeService.gd"
var topics: Dictionary = {}
var clock := 0.0
signal changed
func setup(system) -> void:
	super.setup(system)
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://content/living/live_conversation.json"))
	if parsed is Dictionary:
		for topic in parsed.get("topics",[]):
			if topic is Dictionary and topic.get("id") is String and topic.get("answers") is Array: topics[topic.id] = topic
	topics["faith"] = {"id":"faith","name":"Dinî sohbet · kaynaklı sorular"}
func data() -> Dictionary:
	var root: Dictionary = life.community.data()
	if not root.has("conversation"): root.conversation = {"active":false,"venue":"","topic":"mercy","book":"","log":[],"asked":{},"resolved":{},"pending":{},"present":[],"serial":0}
	if not root.conversation.has("resolved"): root.conversation.resolved = {}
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
		if person==null or person.data.get("dead",false) or guest.get("leaving_worship",false): continue
		if not game.v07_home.guest_positions.has(str(id)): continue
		if not found.has(id): found.append(id)
	return found
func start() -> Dictionary:
	if not game.inside_home or not life.gatherings.venue_valid(life.home_id) or busy(): return result(false,"Sohbet için izinli bir iç mekâna gir.")
	if data().active and data().venue==life.home_id: return result(true)
	data().active = true
	data().serial = 0
	data().venue = life.home_id
	data().present = []
	data().pending = {}
	add_line("Sohbet","Sohbet açıldı. Yalnız burada bulunanlar soru sorabilir.")
	return result(true)
func set_topic(id: String, book_id: String = "") -> Dictionary:
	if id=="own":
		if not book_options().has(book_id): return result(false,"Önce kendi kutsal kitabını yayımla.")
	elif not topics.has(id): return result(false,"Konu bulunamadı.")
	data().topic = id
	data().book = book_id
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
		return str(book.get("pages",[""])[0]).substr(0,450) if not book.get("pages",[]).is_empty() else ""
	return str(topics.get(data().topic,{}).get("text",""))
func send(text: String, mode: String, volume: int) -> Dictionary:
	if text.strip_edges().length()<3 or text.length()>450: return result(false,"3–450 karakter yaz.")
	if life.voice.queue_full(): return result(false,"Ses kuyruğu dolu; konuşmanın bitmesini bekle veya sesi durdur.")
	var opened := start()
	if not opened.ok: return opened
	if data().topic=="own" and not book_options().has(data().book): return result(false,"Kendi öğretin için yayımlanmış kutsal kitap gerekli.")
	var outcome: Dictionary = life.gatherings.broadcast(text,mode,volume)
	if not outcome.ok: return outcome
	data().serial = int(data().serial)+1
	add_line("Sen",text)
	ask_next()
	return result(true,"Söyledin. Cevap için söz isteyen kişiyi seç.")
func question_for(person) -> Dictionary:
	var topic: Dictionary = topics.get(data().topic,{})
	var level: int = int(person.data.get("education",{}).get("faith",0))
	if data().topic in ["mercy","justice","evidence"]: topic = topics.get("evidence" if level>=60 else ("justice" if level>=25 else "mercy"),{})
	if data().topic=="faith":
		var questions: Array = life.faith_books.questions.values()
		if questions.is_empty(): return {}
		var q: Dictionary = questions[posmod(int(person.data.id)+int(level/25),questions.size())]
		var source: Dictionary = life.faith_books.sources[q.source_id]
		return {"id":"faith:"+str(q.id),"question":str(q.followup) if level>=60 else str(q.question),"answers":[{"text":str(q.correct)+" ("+str(source.reference)+")","trust":2,"interest":2,"doubt":-1,"reply":"Kaynağı inceleyip üzerinde düşüneceğim."},{"text":str(q.contradiction),"trust":-3 if level>=20 else -1,"interest":-2,"doubt":3,"reply":"Bu yorum kaynakla çelişiyor; ikna olmadım." if level>=20 else "Bunu başka birine de soracağım."}]}
	if data().topic=="own":
		if not book_options().has(data().book): return {}
		return {"id":"own:"+data().book,"question":"Kitabındaki bu söz günlük hayatımızda neyi değiştiriyor?" if level<40 else "Bu yorumunu kitabının hangi bölümüne dayandırıyorsun?","answers":[{"text":"Kitabımdan okuyup yorumumu açıklayayım: "+excerpt().substr(0,170),"trust":2,"interest":2,"doubt":-1,"reply":"Sözünle kitabını karşılaştırıp düşüneceğim."},{"text":"Kitabı sorgulama; sadece kabul et.","trust":-3,"interest":-3,"doubt":3,"reply":"Soruma cevap alamadım; öğretinden uzaklaşıyorum."}]}
	if topic.is_empty() or level<int(topic.min) or level>int(topic.max): return {}
	var need: String = str(topic.need)
	var needs: Dictionary = life.requests.describe(int(person.data.id))
	if need=="health" and not needs.get("health",false): return {}
	if need=="money" and int(needs.get("money",0))<=0: return {}
	if need=="food" and int(needs.get("food",0))<25: return {}
	return topic
func ask_next() -> void:
	if not data().active or not data().pending.is_empty(): return
	for id in audience():
		var person = npc(id)
		var topic := question_for(person)
		if topic.is_empty(): continue
		var key := str(game.day)+":"+str(person.data.uid)+":"+str(topic.id)
		if data().asked.has(key): continue
		data().asked[key] = true
		while data().asked.size()>512: data().asked.erase(data().asked.keys()[0])
		data().pending = {"npc":id,"key":key,"topic":topic.duplicate(true)}
		if not known(person):
			state.data.known_people[str(person.data.uid)] = true
			add_line(str(person.data.name),"Ben "+str(person.data.name)+". Bir şey sormak istiyorum.")
		add_line(str(person.data.name),str(topic.question))
		return
func answer(index: int) -> Dictionary:
	var pending: Dictionary = data().pending
	if pending.is_empty() or int(pending.npc) not in audience(): return result(false,"Soruyu soran kişi artık burada değil.")
	var person = npc(int(pending.npc))
	if question_for(person).is_empty():
		data().pending = {}
		return result(false,"Kişinin ihtiyacı veya konu değişti; soruyu yeniden değerlendirelim.")
	var options: Array = pending.topic.answers
	if index<0 or index>=options.size(): return result(false,"Geçerli cevap seç.")
	var answer: Dictionary = options[index]
	var key: String = str(pending.key)
	var receipt := "chat:"+key
	if data().resolved.has(receipt): return result(false,"Bu cevap zaten işlendi.")
	data().resolved[receipt] = true
	while data().resolved.size()>512: data().resolved.erase(data().resolved.keys()[0])
	life.community.remember(person.data,receipt,str(answer.reply),int(answer.trust))
	person.data.interest = clampi(int(person.data.get("interest",0))+int(answer.interest),0,100)
	person.data.doubt = clampi(int(person.data.get("doubt",0))+int(answer.doubt),0,100)
	if person.data.get("follower",false): person.data.loyalty = clampi(int(person.data.get("loyalty",0))+int(answer.interest),0,100)
	var member: Dictionary = life.faith_books.data().members.get(str(person.data.uid),{})
	if data().topic=="own" and member.get("book","")==data().book: member.conviction = clampi(int(member.get("conviction",50))+int(answer.interest),0,100)
	data().pending = {}
	add_line("Sen",str(answer.text))
	add_line(str(person.data.name),str(answer.reply))
	life.voice.speak(str(answer.text))
	return result(true,"Cevabın güvenini ve öğretiye yaklaşımını etkiledi. Yardım ihtiyacı ayrıca karşılanmalı.")
func end() -> void:
	if data().active: add_line("Sohbet","Sohbet sona erdi.")
	data().active = false
	data().pending = {}
	var broadcast: Dictionary = life.community.data().broadcast
	if not broadcast.is_empty() and broadcast.get("venue","")==data().venue:
		life.messages.cancel(str(broadcast.get("meeting","")))
		broadcast.clear()
	life.voice.stop()
func tick(delta: float) -> void:
	if not data().active: return
	if not game.inside_home or life.home_id!=data().venue or game.game_over or game.conflict.active(): end(); return
	clock += delta
	if clock<5: return
	clock = 0
	var present := audience()
	for id in present:
		if id not in data().present: add_line("Sohbet",(str(npc(id).data.name) if known(npc(id)) else "Bir ziyaretçi")+" sohbete katıldı.")
	for id in data().present:
		if id not in present: add_line("Sohbet","Bir dinleyici ayrıldı.")
	data().present = present
	if not data().pending.is_empty() and data().pending.npc not in present: data().pending = {}; changed.emit()
	keep_alive(state.now())
	if int(data().serial)>0: ask_next()

func keep_alive(now: float) -> void:
	if not data().active or not game.inside_home or life.home_id!=data().venue: return
	var broadcast: Dictionary = life.community.data().broadcast
	if broadcast.is_empty() or broadcast.get("venue","")!=data().venue: return
	broadcast.until = now+60
	var meeting: Dictionary = state.data.meetings.get(broadcast.get("meeting",""),{})
	if not meeting.is_empty() and meeting.get("status","") in ["scheduled","gathering"]:
		meeting.duration = maxf(float(meeting.get("duration",60)),now-float(meeting.starts_at)+60)
