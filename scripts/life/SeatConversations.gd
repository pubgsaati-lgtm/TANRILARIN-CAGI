extends "res://scripts/life/LifeService.gd"

const CHOICES := {"listen":"Derdini dinle; sözünü kesmeden anlamaya çalış.","values":"İnancını anlat; sorularını cevapla.","demand":"Bağlılığını kanıtlamasını iste."}

func can_talk(identifier: int) -> bool:
	return game.inside_home and not game.v07_home.editing and nearby(npc(identifier)) and game.v07_home.seats.seated(identifier)

func talk(identifier: int, choice: String) -> Dictionary:
	if not CHOICES.has(choice) or busy() or not can_talk(identifier): return result(false,"Oturmuş ziyaretçinin yanına yaklaş.")
	var person = npc(identifier)
	var key: String = "seated_chat:"+str(person.data.get("uid",""))
	var cooldowns: Dictionary = life.powers.data().cooldowns
	if float(cooldowns.get(key,0))>state.now(): return result(false,"Biraz düşünmek istiyorum; bu sohbeti daha sonra sürdürelim.")
	if not life.personality.fresh(person.data,choice): return result(false,"Aynı konuyu tekrar ediyoruz; önce verdiğin sözleri ve yeni gelişmeleri konuşalım.")
	var trust := 4
	var loyalty := 2
	var response: String = life.personality.greeting(person.data)
	if life.personality.reluctant(person.data): trust = 1; loyalty = 0
	if choice=="values":
		var skeptical: bool = person.data.get("belief_stance","")=="kuşkucu"
		trust = -1 if skeptical else 2
		trust += life.progression.affinity(person.data)
		loyalty = 0 if skeptical else 3
		response = "Hâlâ sorularım var; hemen ikna olmadım." if skeptical else "Anlattıkların bana yakın geldi; daha fazlasını dinlemek isterim."
	elif choice=="demand":
		trust = -4
		loyalty = -3
		response = "Beni zorlamanı istemiyorum. Bağlılık benim kararım."
	person.data.trust = clampi(int(person.data.get("trust",0))+trust,0,100)
	person.data.loyalty = clampi(int(person.data.get("loyalty",0))+loyalty,0,100)
	cooldowns[key] = state.now()+720
	life.personality.remember_topic(person.data,choice)
	life.community.remember(person.data,key+":"+str(state.now()),response,0)
	person.say(response,6)
	return result(true,"%s: “%s” · Güven %+d · Sadakat %+d" % [person.data.name,response,trust,loyalty])
