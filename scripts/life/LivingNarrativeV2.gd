extends "res://scripts/life/LifeService.gd"
## Persistent, grounded village stories. No fabricated people, houses, books or followers.
## Stored beneath life.living and validated independently of the existing chapter.
const MAX_EVENTS := 240
const MAX_RUMORS := 100
const MAX_DIALOGUES := 96
const MAX_COPIES := 8

func data() -> Dictionary:
	var root: Dictionary = life.powers.data()
	if not root.has("story_v2"):
		root.story_v2 = {"version":1,"entries":[],"keys":{},"rumors":[],"dialogues":{},"post_sermon":{},"copy_jobs":[],"last_day":int(state.now()/1440)-1,"serial":0}
	return root.story_v2

func record(kind: String, key: String, message: String, region: String = "") -> void:
	if key.is_empty() or data().keys.has(key): return
	var ledger: Dictionary = data()
	ledger.keys[key] = true
	ledger.serial = int(ledger.serial)+1
	ledger.entries.append({"kind":kind,"key":key,"text":message.left(360),"region":region if not region.is_empty() else str(state.data.region_id),"at":int(state.now())})
	if ledger.entries.size()>MAX_EVENTS:
		var obsolete: Dictionary = ledger.entries.pop_front()
		ledger.keys.erase(obsolete.key)

func by_uid(uid: String) -> Dictionary:
	for region in ["karakuyu","sile"]:
		for person in life.regions.people(region):
			if str(person.get("uid",""))==uid and not person.get("dead",false): return person
	return {}

func by_household(person: Dictionary) -> Array:
	var found: Array = []
	var region: String = str(person.get("uid","")).get_slice(":",0)
	var household: String = str(person.get("household_id",""))
	if household.is_empty(): return found
	for member in life.regions.people(region):
		if str(member.get("household_id",""))==household and str(member.get("uid",""))!=str(person.get("uid","")) and not member.get("dead",false):
			found.append(member)
	return found

func name_for(uid: String) -> String:
	var profile: Dictionary = by_uid(uid)
	return str(profile.get("name","Köylü"))

func _seed_rumor(source: Dictionary, topic: String, message: String) -> void:
	var uid: String = str(source.get("uid",""))
	if uid.is_empty(): return
	var key: String = topic+":"+uid+":"+str(int(state.now()/1440))
	for rumor in data().rumors:
		if str(rumor.get("key",""))==key: return
	data().rumors.append({"key":key,"region":str(state.data.region_id),"topic":topic,"text":message.left(200),"holders":[uid],"told":{},"at":int(state.now())})
	if data().rumors.size()>MAX_RUMORS: data().rumors.pop_front()

# Text-based motifs: deterministic, offline, and never claims to understand
# arbitrary free prose. Old books without metadata remain valid.
func book_theme(book: Dictionary) -> String:
	var prose: String = " ".join(PackedStringArray(book.get("pages",[]))).to_lower()
	for entry in [["merhamet","dayanışma"],["yardım","dayanışma"],["adalet","adalet"],["eşitlik","adalet"],["bilgi","bilgi"],["öğren","bilgi"],["gizem","gizem"],["rüya","gizem"]]:
		if str(entry[0]) in prose: return str(entry[1])
	return "düşünce"

func on_book_created(book_id: int) -> void:
	var index: int = game._v07_book_index(book_id)
	if index<0: return
	var book: Dictionary = game.books[index]
	book.theme = book_theme(book)
	book.edition = int(book.get("edition",1))
	record("book","published:"+str(book_id),str(book.get("title","Eser"))+" yazıldı · konu: "+str(book.theme)+".")

func reader_comment(book: Dictionary, person) -> String:
	var theme: String = str(book.get("theme",book_theme(book)))
	var reply: String = {"dayanışma":"Yardım etmeyi yazmışsın. Bununla yalnızca sözünü mü kastediyorsun, davranışını da mı?","adalet":"Adaleti anlatmışsın. Peki bir anlaşmazlıkta iki tarafı da dinler misin?","bilgi":"Bilgiden söz etmişsin. Bir düşüncenin yanlış olduğunu anlarsan değiştirir misin?","gizem":"Gizemlerden bahsetmişsin. Emin olmadığımız konularda nasıl konuşmalıyız?","düşünce":"Yazdıklarını okudum. Katılmadığım yerde beni de dinler misin?"}.get(theme,"Yazdıklarını okudum. Sorularımı dinler misin?")
	return str(person.data.name)+": "+reply

func on_book_read(person, book_id: int) -> void:
	if person==null or not person.data.get("read_books",{}).has(str(book_id)): return
	var index: int = game._v07_book_index(book_id)
	if index<0: return
	var book: Dictionary = game.books[index]
	record("book","read:"+str(person.data.uid)+":"+str(book_id),str(person.data.name)+" ‘"+str(book.get("title","Eser"))+"’ kitabını okudu.")
	_seed_rumor(person.data,"book:"+str(book_id),str(person.data.name)+" ‘"+str(book.get("title","Eser"))+"’ kitabının "+book_theme(book)+" yönü hakkında düşünüyor.")

func gossip(speaker, listener) -> void:
	if speaker==null or listener==null or speaker==listener or not speaker.visible or not listener.visible: return
	if speaker.position.distance_to(listener.position)>90.0: return
	if speaker.move_mode not in ["market","tavern"] or listener.move_mode not in ["market","tavern"]: return
	var first: String = str(speaker.data.uid)
	var second: String = str(listener.data.uid)
	for rumor in data().rumors:
		if str(rumor.region)!=str(state.data.region_id) or first not in rumor.holders or second in rumor.holders: continue
		var transfer: String = first+">"+second
		if rumor.told.has(transfer) or rumor.holders.size()>=24: continue
		rumor.told[transfer] = true
		rumor.holders.append(second)
		var skewed: bool = str(listener.data.get("belief_stance",""))=="kuşkucu"
		var wording: String = "Duyduğum kesin olmayabilir: "+str(rumor.text) if skewed else str(rumor.text)
		life.community.remember(listener.data,"heard:"+str(rumor.key),wording,0)
		record("gossip","pass:"+str(rumor.key)+":"+second,str(speaker.data.name)+" duyduklarını "+str(listener.data.name)+" ile paylaştı.")
		break

func on_help(person, help_kind: String) -> void:
	if person==null: return
	var uid: String = str(person.data.uid)
	record("aid","aid:"+uid+":"+str(int(state.now()/1440))+":"+help_kind,str(person.data.name)+" zor gününde destek gördü.")
	_seed_rumor(person.data,"help",str(person.data.name)+" yardım aldığını komşularına anlatıyor.")

func on_sermon(listeners: Array) -> void:
	for person in listeners:
		if person==null or not game.villagers.has(person) or person.data.get("dead",false): continue
		var uid: String = str(person.data.uid)
		if data().post_sermon.size()>=96 and not data().post_sermon.has(uid): continue
		var concern: String = "Sözlerini günlük hayatımızda nasıl uygulayacağız?"
		match str(person.data.get("belief_stance","")):
			"kuşkucu": concern = "Söylediklerinin dayanağı nedir? Şüphelerimi anlatabilir miyim?"
			"araştırmacı": concern = "Bu düşüncelerini kitaplarınla karşılaştırabilir miyiz?"
			"bağımsız": concern = "Katılmasam da fikirlerimi özgürce söyleyebilir miyim?"
		data().post_sermon[uid] = {"sermon":int(game.sermon_count),"question":concern,"answered":false,"until":int(state.now())+4320}
		record("sermon","reaction:"+uid+":"+str(game.sermon_count),str(person.data.name)+" vaazdan sonra soru sormak istiyor.")
		# Relatives do not automatically adopt each other's views.
		for relative in by_household(person.data):
			if str(relative.get("belief_stance",""))==str(person.data.get("belief_stance","")): continue
			life.community.remember(person.data,"family_question:"+str(game.sermon_count),str(relative.get("name","Bir yakını"))+" evde bu konuda farklı düşünüyor.",0)
			break
		_seed_rumor(person.data,"sermon",str(person.data.name)+" meydanda duyduğu vaazı düşünüyor.")

func sermon_question(person) -> bool:
	if person==null: return false
	var q: Dictionary = data().post_sermon.get(str(person.data.uid),{})
	return not q.is_empty() and not bool(q.get("answered",false)) and float(q.get("until",0))>=state.now()

func answer_sermon(identifier: int, choice: String) -> Dictionary:
	var person = npc(identifier)
	if person==null or not nearby(person) or busy() or choice not in ["listen","argue"]: return result(false,"Yüz yüze ve uygun zamanda konuşmanız gerekiyor.")
	if not sermon_question(person): return result(false,"Bekleyen vaaz sorusu yok.")
	var question: Dictionary = data().post_sermon[str(person.data.uid)]
	question.answered = true
	var score: int = 2 if choice=="listen" else -1
	person.data.trust = clampi(int(person.data.get("trust",0))+score,0,100)
	var message: String = "Fikrimi dinlediğin için teşekkür ederim. Üzerine düşüneceğim." if choice=="listen" else "Sözümü kesmen beni uzaklaştırdı; zamanla yeniden konuşabiliriz."
	life.community.remember(person.data,"sermon_answer:"+str(question.sermon),message,0)
	record("sermon","sermon_answer:"+str(person.data.uid)+":"+str(question.sermon),str(person.data.name)+" ile vaaz üzerine konuşuldu.")
	return result(true,message)

func talk(identifier: int, choice: String) -> Dictionary:
	var person = npc(identifier)
	if person==null or not nearby(person) or busy() or not known(person): return result(false,"Tanıdığın köylüyle yüz yüze konuş.")
	if choice not in ["listen","ask","followup"]: return result(false,"Konuşma seçeneği geçersiz.")
	var uid: String = str(person.data.uid)
	var yesterday: int = int(state.now()/1440)
	var prior: Dictionary = data().dialogues.get(uid,{})
	if prior.get("day",-1)==yesterday and prior.get("choice","")!="": return result(false,"Bugün konuştunuz. Yarın devam edebilirsiniz.")
	var progress: int = int(prior.get("stage",0))
	if (choice=="listen" and progress!=0) or (choice=="ask" and progress!=1) or (choice=="followup" and progress!=2):
		return result(false,"Konuşma aşaması henüz açık değil.")
	if data().dialogues.size()>=MAX_DIALOGUES and not data().dialogues.has(uid):
		data().dialogues.erase(data().dialogues.keys()[0])
	var topic: String = life.personality.topic(person.data)
	var family: Array = by_household(person.data)
	var family_line: String = " Evde "+str(family[0].get("name","bir yakını"))+" ile de bunu konuşuyoruz." if not family.is_empty() else ""
	var message: String = ""
	match choice:
		"listen": message = life.personality.response_line(person.data,"listen")+family_line
		"ask": message = "Bunu düşünmemin nedeni yaşadıklarım ve köyde gördüklerim. "+life.personality.response_line(person.data,"values")+family_line
		"followup": message = "Dünkü sözümüz aklımda. Birlikte konuşmaya devam edebiliriz."+family_line
	data().dialogues[uid] = {"day":yesterday,"choice":choice,"stage":mini(3,progress+1),"topic":topic,"text":message.left(360)}
	life.community.remember(person.data,"deep_chat:"+str(yesterday),message.left(200),0)
	if progress==2: _seed_rumor(person.data,"conversation","Köyde iki kişi günlerdir uzun bir konuyu tartışıyor.")
	record("conversation","talk:"+uid+":"+str(yesterday),str(person.data.name)+" ile "+str(topic)+" üzerine konuşuldu.")
	return result(true,message)

func family_info(identifier: int) -> Dictionary:
	var person = npc(identifier)
	if person==null or not nearby(person) or not known(person): return result(false,"Aileyi öğrenmek için tanışıp yaklaş.")
	var family: Array = by_household(person.data)
	if family.is_empty(): return result(true,"Yakın hanesinde başka kayıtlı yaşayan aile bireyi yok.")
	var names: Array[String] = []
	for record in family: names.append(str(record.get("name","")))
	var home: String = str(person.data.get("residence",""))
	record("family","family_talk:"+str(person.data.uid)+":"+str(int(state.now()/1440)),str(person.data.name)+" ailesinden söz etti.")
	return result(true,"Aynı hanede: "+", ".join(names)+". Ev: "+str(state.data.properties.get(home,{}).get("name","Bilgi yok"))+". Yakınların kendi görüşleri olabilir.")

func invite_neighbor() -> Dictionary:
	if not game.inside_home: return result(false,"Komşunu davet etmek için evine gir.")
	for person in game.villagers:
		if not known(person) or int(person.data.get("trust",0))<45: continue
		if not life.home_visitors.available(person): continue
		var outcome: Dictionary = life.home_visitors.request(int(person.data.id))
		if outcome.ok: record("family","visit:"+str(person.data.uid)+":"+str(int(state.now()/1440)),str(person.data.name)+" ev ziyaretine davet edildi.")
		return outcome
	return result(false,"Davet edilebilecek uygun komşu bulunamadı.")

func request_scribe(book_id: int, copies: int) -> Dictionary:
	if copies<1 or copies>MAX_COPIES or busy(): return result(false,"Kâtip siparişi için köyde ol ve 1–8 nüsha seç.")
	var index: int = game._v07_book_index(book_id)
	if index<0 or not game.books[index] is Dictionary: return result(false,"Yalnız kendi yazdığın mevcut bir eser çoğaltılabilir.")
	if game.coins<copies*2 or data().copy_jobs.size()>=12: return result(false,"Kâtip için her nüsha 2 altın ve boş sipariş yeri gerekiyor.")
	var scribe: Dictionary = {}
	for person in life.regions.people(str(state.data.region_id)):
		if person.get("dead",false) or person.get("employment","")=="unemployed" or str(person.get("job","")) not in ["Dokumacı","Terzi"]: continue
		if life.operations.reserved(str(person.get("uid",""))): continue
		var occupied: bool = false
		for pending in data().copy_jobs:
			if str(pending.get("scribe",""))==str(person.get("uid","")): occupied = true
		if occupied: continue
		scribe = person
		break
	if scribe.is_empty(): return result(false,"Çalışan kâtip/terzi bulunamadı.")
	game.coins -= copies*2
	data().copy_jobs.append({"book":book_id,"copies":copies,"due":int(state.now())+1440,"region":str(state.data.region_id),"scribe":str(scribe.uid)})
	record("book","scribe:"+str(data().serial)+":"+str(state.now()),str(scribe.name)+" "+str(copies)+" nüshalık çoğaltma siparişini aldı.")
	return result(true,"Sipariş gerçek kâtibe verildi; 1 oyun günü sonra nüshalar teslim edilecek. Ücret ödendi.")

func _finish_copies(now: float) -> void:
	for i in range(data().copy_jobs.size()-1,-1,-1):
		var job: Dictionary = data().copy_jobs[i]
		if now<float(job.due): continue
		var scribe: Dictionary = by_uid(str(job.scribe))
		if scribe.is_empty():
			# Never lose a paid job when the worker dies, moves or is unavailable.
			job.due = int(now)+1440
			continue
		var index: int = game._v07_book_index(int(job.book))
		if index<0:
			# Keep paid obligation pending if the book catalogue cannot be located.
			job.due = int(now)+1440
			continue
		game.books[index].copies = int(game.books[index].get("copies",0))+int(job.copies)
		scribe.money = int(scribe.get("money",0))+int(job.copies)
		record("book","scribe_delivered:"+str(job.scribe)+":"+str(job.due),str(scribe.name)+" "+str(job.copies)+" nüshayı teslim etti.")
		data().copy_jobs.remove_at(i)

func _causal_event(day: int) -> void:
	# Grounded village needs only: no random plague/fire, item creation or money.
	for person in life.regions.people(str(state.data.region_id)):
		if person.get("dead",false): continue
		var uid: String = str(person.get("uid",""))
		var condition: String = ""
		var description: String = ""
		if person.get("life_statuses",{}).has("wound"):
			condition="wound"
			description=str(person.name)+" yaralı ve yardıma ihtiyaç duyuyor."
		elif int(person.get("life_hunger",0))>=55:
			condition="hunger"
			description=str(person.name)+" günlerdir düzgün beslenemiyor."
		elif int(person.get("housing_distress",0))>=3:
			condition="home"
			description=str(person.name)+" ailesi barınma sıkıntısı yaşıyor."
		if condition.is_empty(): continue
		var key: String = "need:"+uid+":"+condition+":"+str(int(day/3))
		if data().keys.has(key): continue
		record("need",key,description)
		return
	# Real damaged properties may need attention even if no human need was raised.
	for identifier in state.data.properties:
		var property: Dictionary = state.data.properties[identifier]
		if str(property.get("region",""))!=str(state.data.region_id) or int(property.get("damage",0))<=0: continue
		var damage_key: String = "roof:"+str(identifier)+":"+str(int(day/3))
		if data().keys.has(damage_key): continue
		record("need",damage_key,str(property.get("name","Köy binası"))+" hasarlı. Onarım gereksinimi sürüyor.")
		return

func family_evening() -> void:
	# Rumours can pass through a real household only while both members
	# are actually resting at home. No offscreen actor is invented or moved.
	var residents: Array = life.regions.people(str(state.data.region_id))
	for first in residents:
		if first.get("dead",false) or not first.get("inside",false) or str(first.get("household_id","")).is_empty(): continue
		for second in residents:
			if second==first or second.get("dead",false) or not second.get("inside",false): continue
			if str(first.get("household_id",""))!=str(second.get("household_id","")): continue
			if str(first.get("residence",""))!=str(second.get("residence","")): continue
			for rumor in data().rumors:
				var from_uid: String = str(first.get("uid",""))
				var to_uid: String = str(second.get("uid",""))
				if from_uid not in rumor.holders or to_uid in rumor.holders or rumor.holders.size()>=24: continue
				rumor.holders.append(to_uid)
				rumor.told["home:"+from_uid+">"+to_uid] = true
				life.community.remember(second,"heard:"+str(rumor.key),"Evde duyduğum: "+str(rumor.text),0)
				record("gossip","home:"+str(rumor.key)+":"+to_uid,str(first.get("name",""))+" evinde "+str(second.get("name",""))+" ile konuştu.")
				return

func advance(now: float) -> void:
	_finish_copies(now)
	if int(fposmod(now,1440.0)/60.0)>=20: family_evening()
	var day: int = int(now/1440)
	if day<=int(data().last_day): return
	data().last_day = day
	_causal_event(day)

func journal(offset: int = 0) -> void:
	life.quick.clear("KÖYÜN YAŞAM GÜNLÜĞÜ · HİKÂYE V2")
	var events: Array = data().entries.duplicate()
	events.reverse()
	var page: int = clampi(offset,0,maxi(0,events.size()-1))
	life.quick.feedback.text = "Gün %d · %d yaşanmış kayıt · %d söylenti izi · %d kâtip siparişi. Söylentiler doğrulanmış olay sayılmaz." % [game.day,events.size(),data().rumors.size(),data().copy_jobs.size()]
	if events.is_empty(): life.quick.feedback.text += "\nHenüz yeni hikâye kaydı oluşmadı."
	for entry in events.slice(page,mini(page+12,events.size())):
		var label := Label.new()
		label.text = "Gün %d · %s · %s" % [int(entry.at/1440)+1,str(entry.kind),str(entry.text)]
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = 550
		life.quick.content.add_child(label)
	if page>0: life.quick.button("Daha yeni olaylar",func(): journal(maxi(0,page-12)))
	if page+12<events.size(): life.quick.button("Daha eski olaylar",func(): journal(page+12))
	life.quick.button("İlk bölüm günlüğüne dön",func(): life.first_chapter.show_journal())
	life.quick.button("Kapat",func(): life.quick.hide())
