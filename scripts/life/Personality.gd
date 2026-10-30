extends "res://scripts/life/LifeService.gd"

func latest(profile: Dictionary) -> Dictionary:
	var memories: Array = profile.get("community_memories",[])
	for index in range(memories.size()-1,-1,-1):
		var memory: Dictionary = memories[index]
		var key: String = memory.get("key","")
		if key.begins_with("quest") or key.begins_with("care_") or key.begins_with("aid_") or key.begins_with("business_open"):
			return memory
	return {}

# A rumor enters this response only if this NPC actually heard it.
# It must remain explicitly uncertain; repeated hearsay is not evidence.
func last_heard_rumor(profile: Dictionary) -> String:
	var memories: Array = profile.get("community_memories",[])
	for index in range(memories.size()-1,-1,-1):
		var memory: Dictionary = memories[index]
		if str(memory.get("key","")).begins_with("heard:"): return str(memory.get("text","")).left(190)
	return ""

func reluctant(profile: Dictionary) -> bool:
	var memories: Array = profile.get("community_memories",[])
	for index in range(memories.size()-1,-1,-1):
		var memory: Dictionary = memories[index]
		var key: String = memory.get("key","")
		if key.begins_with("care_ok:"): return false
		if key.begins_with("care_fail:"): return state.now()-float(memory.at)<10080
		if key.begins_with("quest:"): return false
		if key.begins_with("quest_failed:"): return state.now()-float(memory.at)<10080
	return false

func topic(profile: Dictionary) -> String:
	var statuses: Dictionary = profile.get("life_statuses",{})
	for status in ["grief","illness","wound","nightmare"]:
		if statuses.has(status): return status+":"+str(statuses[status].get("started_at",0))
	if int(profile.get("life_hunger",0))>=50: return "hunger"
	if int(profile.get("money",0))<10: return "poverty"
	var memory := latest(profile)
	if not memory.is_empty(): return str(memory.key)
	var event := personal_event(profile)
	if not event.is_empty(): return str(event.key)
	return "introduction"

# Variation is presentation-only: it must never change the reward topic.
func line(profile: Dictionary, lines: Array) -> String:
	return str(lines[posmod((str(profile.get("uid",""))+str(int(state.now()/1440))).hash(),lines.size())])

func personal_event(profile: Dictionary) -> Dictionary:
	var memories: Array = profile.get("community_memories",[])
	for index in range(memories.size()-1,-1,-1):
		var memory: Dictionary = memories[index]
		var key: String = memory.get("key","")
		for prefix in ["funeral:","death:","witness_heal:","lesson:","meeting_","noise_","complaint_","mediate_"]:
			if key.begins_with(prefix) and not str(memory.get("text","")).is_empty(): return memory
	return {}

func greeting(profile: Dictionary) -> String:
	var text := contextual_greeting(profile)
	if profile.get("follower",false) and profile.get("uniform_mode","daily")!="hidden" and life.get("doctrine")!=null:
		text = str(life.doctrine.data().greeting)+" "+text
	return text

func contextual_greeting(profile: Dictionary) -> String:
	var response := ""
	var statuses: Dictionary = profile.get("life_statuses",{})
	if statuses.has("grief"):
		response = line(profile,["Kaybımızdan sonra ev çok sessiz. Biraz yanımda kalır mısın?","Yas tutuyorum; bugün konuşmaktan çok birinin yanımda olmasına ihtiyacım var."])
	elif statuses.has("illness") or statuses.has("wound"):
		response = line(profile,["İş yapacak hâlim yok; önce şu ağrıdan kurtulmalıyım.","Şu ağrı dinmeden başka bir şeye odaklanamıyorum."])
	elif statuses.has("nightmare"):
		response = "Gece yine kötü bir düş gördüm; uykusuzluk beni yoruyor."
	elif int(profile.get("life_hunger",0))>=50:
		response = line(profile,["Bugün doğru dürüst yemek yiyemedim.","Önce bir sıcak yemek bulsam; açken konuşmaya odaklanamıyorum."])
	elif int(profile.get("money",0))<10:
		response = "Geçim derdindeyim. Önce işimi ve soframı düşünmem gerekiyor."
	if reluctant(profile):
		return (response+" " if not response.is_empty() else "")+"Geçen sefer de yardım edecektin. Bu kez söz değil, davranış görmek istiyorum."
	if not response.is_empty(): return response
	var memory := latest(profile)
	if not memory.is_empty():
		var key: String = memory.key
		if key.begins_with("business_open"): return "Dükkânı açabildim. Desteğini unutmadım; bir ara uğra."
		if key.begins_with("quest:"): return line(profile,["Sözünü tuttun. Artık anlattıklarını daha dikkatli dinliyorum.","Verdiğin sözü yerine getirdiğini unutmadım. Bugün seni dinleyebilirim."])
		if key.begins_with("aid_"): return line(profile,["Zor günümde yardım ettin; bunu unutmadım.","Geçen yardımın beni rahatlattı. Hâlimi sorman da iyi geliyor."])
	if not bool(state.data.known_people.get(str(profile.get("uid","")),false)):
		return "Ben %s. Mesleğim %s; yolun buralara yeni mi düştü?" % [profile.get("name",""),profile.get("job","köy işleri")]
	var event := personal_event(profile)
	if not event.is_empty(): return "Aklımda kalan bir şey var: "+str(event.text)
	var rumor: String = last_heard_rumor(profile)
	if not rumor.is_empty(): return "Köyde bir haber duydum; doğruluğundan emin değilim. "+rumor
	if int(profile.get("trust",0))>=75:
		return line(profile,["Sana güveniyorum; gelecek kaygımı herkesle paylaşamıyorum. Biraz dinler misin?","Bazen yarına dair kaygılarımı içime atıyorum. Seninle konuşmak iyi geliyor."])
	match str(profile.get("belief_stance","")):
		"kuşkucu": return "Söylediklerini dinlerim ama sorularım da olacak."
		"araştırmacı": return "Bugün yeni bir şey öğrendin mi? Sebeplerini konuşalım."
		"bağımsız": return "Sohbet edebiliriz; kararlarımı kendim veririm."
	return line(profile,["Hoş geldin. Bugün senin günün nasıl geçti?","Biraz soluklanıp konuşmak iyi gelir. Neler anlatacaksın?"])

func repeat_response(profile: Dictionary) -> String:
	return line(profile,["Bunu daha önce konuşmuştuk. Söylediklerim hâlâ geçerli; biraz zaman ver.","Aynı soruyu yeniden sordun. Yeni bir gelişme olursa sana anlatırım."])

func reward_key(profile: Dictionary, choice: String) -> String:
	return "conversation_topic:"+str(profile.uid)+":"+choice+":"+str(topic(profile).hash())

func fresh(profile: Dictionary, choice: String) -> bool:
	return not life.powers.data().cooldowns.has(reward_key(profile,choice))

func remember_topic(profile: Dictionary, choice: String) -> void:
	life.powers.data().cooldowns[reward_key(profile,choice)] = state.now()

func spoken(ok: bool, speech: String, trust: int = 0, loyalty: int = 0) -> Dictionary:
	return {"ok":ok,"reason":speech,"dialogue":speech,"effects":{"trust":trust,"loyalty":loyalty}}

# Refusal memory uses the existing saved numeric cooldown ledger. Merely opening
# a profile never calls this: consequences require an actual request in person.
func refuse(person, subject: String, speech: String) -> Dictionary:
	var ledger: Dictionary = life.powers.data().cooldowns
	var key := "social_refusal:"+str(person.data.uid)+":"+subject
	var count := int(ledger.get(key+":count",0)) if float(ledger.get(key,0))>state.now() else 0
	count += 1
	ledger[key] = state.now()+1440
	ledger[key+":count"] = mini(count,10)
	var before := int(person.data.get("trust",0))
	if count>1:
		person.data.trust = maxi(0,before-mini(count,4))
		person.data.hostility = mini(100,int(person.data.get("hostility",0))+2)
		person.data.anger = mini(100,int(person.data.get("anger",0))+5)
		speech = "Cevabımı verdim. Üstelemeyi bırak." if count>=3 else "Lütfen ısrar etme. "+speech
		if count>=3 and not game.inside_home and nearby(person) and int(person.data.get("hostility",0))>=60 and int(person.data.get("anger",0))>=70 and not game.conflict.active():
			person.data.attack_target = -2
			person.data.attack_reason = "tekrarlanan baskı"
			person.data.lethal = false
			person.data.combat_started = game.conflict.clock
			speech = "Yeter artık! Üstüme gelme!"
			game._event(str(person.data.name)+" tekrarlanan baskı yüzünden saldırganlaştı.")
	person.say(speech,4)
	return spoken(false,speech,int(person.data.get("trust",0))-before)

func response_line(profile: Dictionary, choice: String) -> String:
	if choice=="values":
		match str(profile.get("belief_stance","")):
			"kuşkucu": return "Bunu doğru kabul etmem için hangi gerekçeye dayanıyorsun? Yalnızca inan demen beni ikna etmez."
			"araştırmacı": return "Bu düşüncenin günlük hayatta neyi değiştirdiğini merak ediyorum. Bir örnek üzerinden konuşalım."
			"bağımsız": return "Söylediğini düşüneceğim. Katılmadığım yerde kendi kararımı vermeme de alan bırak."
		return line(profile,["Anlattığının merhametle ilgili kısmını anlıyorum. Zor durumda kalana nasıl davranacağımızı konuşalım.","Sözlerin kadar davranışlarına da bakarım. Bunu yaşamında nasıl uyguluyorsun?"])
	var subject := topic(profile)
	if subject.begins_with("grief:"): return "En çok sıradan anlarda yokluğunu hissediyorum. Çözüm aramana gerek yok; bir süre dinlemen yeter."
	if subject.begins_with("illness:") or subject.begins_with("wound:"): return "Günlük işlerimi bile yarım bırakıyorum. Önce dinlenip iyileşmem gerekiyor; sonra yeniden çalışabilirim."
	if subject.begins_with("nightmare:"): return "Uyandığımda düş bitmiş oluyor ama huzursuzluk kalıyor. Bugün biraz sakinliğe ihtiyacım var."
	if subject=="hunger": return "Elimdeki yiyecek yetmedi. Bugün sofrayı kurmak için bir parça ekmek bile işimi görür."
	if subject=="poverty": return "Kazandığım para temel ihtiyaçlara gidiyor. Önce düzenli bir iş bulup kendi geçimimi sağlamak istiyorum."
	if reluctant(profile): return "Beni dinlediğini duymak güzel, ama kırgınlığım hemen geçmez. Yeniden güvenmek için zaman ve tutulmuş sözler gerekiyor."
	if subject.begins_with("aid_"): return "Yardımın o gün işimi kolaylaştırdı. Şimdi yeniden kendi düzenimi kurmaya çalışıyorum."
	if subject.begins_with("quest:"): return "Sözünle davranışın birbirini tuttu. Bir dahaki sıkıntımda konuşabileceğimizi bilmek iyi geliyor."
	if not personal_event(profile).is_empty(): return "Yaşadığım o olay hâlâ aklımda. Herkes aynı şeyi hissetmeyebilir; ben biraz sindirmeye çalışıyorum."
	var hearsay: String = last_heard_rumor(profile)
	if not hearsay.is_empty(): return "Komşulardan bir şey duydum ama emin değilim: "+hearsay
	return line(profile,["Günün çoğu işlerle geçti. Biraz durup birinin hâlimi sorması iyi geliyor; senin günün nasıldı?","Bazen iş güç arasında komşularla bile konuşamıyoruz. Şu birkaç sakin dakika bana iyi geldi.","Bugün aklım yarım kalan işlerimdeydi. Senin anlatmak istediğin bir şey var mı?"])

func converse(identifier: int, choice: String, seated: bool = false) -> Dictionary:
	var person = npc(identifier)
	if not nearby(person) or busy() or choice not in ["listen","values","demand"]: return result(false,"Şu an konuşmak için uygun değil.")
	var key := "conversation_wait:"+str(person.data.uid)
	if choice=="demand":
		var refusal := refuse(person,"demand","Israr etmen beni yakınlaştırmıyor. Kararıma saygı göster.")
		var before_trust := int(person.data.trust)
		var before_loyalty := int(person.data.get("loyalty",0))
		person.data.trust = maxi(0,before_trust-(4 if seated else 3))
		person.data.loyalty = maxi(0,before_loyalty-(3 if seated else 2))
		refusal.ok = true
		refusal.effects.trust += int(person.data.trust)-before_trust
		refusal.effects.loyalty = int(person.data.loyalty)-before_loyalty
		life.powers.data().cooldowns[key] = state.now()+720
		if seated: life.powers.data().cooldowns["seated_chat:"+str(person.data.uid)] = state.now()+720
		return refusal
	if not fresh(person.data,choice): return spoken(false,repeat_response(person.data))
	var trust := 1 if reluctant(person.data) else (4 if seated else 2)
	var loyalty := 2 if seated and not reluctant(person.data) else 0
	var response := response_line(person.data,choice)
	if person.move_mode == "work": response = "Şu an iş başındayım, kısa konuşabilirim. "+response
	if choice=="values":
		trust = -1 if person.data.get("belief_stance","")=="kuşkucu" else (2 if seated else 1)
		trust += life.progression.affinity(person.data)
		if not seated: trust += mini(0,int(ceil(float(life.requests.social_modifier(person.data))/10.0)))
		loyalty = 0 if trust<0 else (3 if seated else 1)
	var cooldowns: Dictionary = life.powers.data().cooldowns
	# Distinct turns remain available; the reward budget is shared with seated chat.
	if float(cooldowns.get(key,0))>state.now() or float(cooldowns.get("seated_chat:"+str(person.data.uid),0))>state.now():
		trust = mini(0,trust)
		loyalty = 0
	var previous_trust := int(person.data.trust)
	var previous_loyalty := int(person.data.get("loyalty",0))
	person.data.trust = clampi(int(person.data.trust)+trust,0,100)
	person.data.loyalty = clampi(int(person.data.get("loyalty",0))+loyalty,0,100)
	remember_topic(person.data,choice)
	cooldowns[key] = state.now()+720
	if seated: cooldowns["seated_chat:"+str(person.data.uid)] = state.now()+720
	person.say(response,5)
	return spoken(true,response,int(person.data.trust)-previous_trust,int(person.data.loyalty)-previous_loyalty)

func tick() -> void:
	if game.inside_home or busy() or life.panel.visible or life.quick.visible: return
	for person in game.villagers:
		if not person.visible or person.data.get("dead",false) or person.move_mode not in ["market","morning","routine"] or person.position.distance_to(game.player.position)>160: continue
		if int(person.data.get("trust",0))<45 or life.escort.reserved(person.data) or life.operations.reserved(str(person.data.uid)): continue
		var key := "request_visit:"+str(person.data.uid)
		if float(life.powers.data().cooldowns.get(key,0))>state.now(): continue
		if not known(person) and life.calls.queue.is_empty() and not reluctant(person.data):
			life.powers.data().cooldowns[key] = state.now()+1440
			life.calls.queue.append({"id":int(person.data.id),"need":"introduction","expires":state.now()+120})
			person.say("Müsaitsen tanışmak isterim.",4)
			return
		var need: Dictionary = life.requests.describe(int(person.data.id))
		if not need.health and int(need.food)<60: continue
		if life.calls.queue.any(func(entry): return int(entry.id)==int(person.data.id)): continue
		life.powers.data().cooldowns[key] = state.now()+1440
		life.calls.queue.append({"id":int(person.data.id),"need":"health" if need.health else "food","expires":state.now()+120})
		person.say("Müsaitsen bir derdimi anlatabilir miyim?",4)
		return
