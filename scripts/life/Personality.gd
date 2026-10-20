extends "res://scripts/life/LifeService.gd"

func latest(profile: Dictionary) -> Dictionary:
	var memories: Array = profile.get("community_memories",[])
	for index in range(memories.size()-1,-1,-1):
		var memory: Dictionary = memories[index]
		var key: String = memory.get("key","")
		if key.begins_with("quest") or key.begins_with("aid_") or key.begins_with("business_open"):
			return memory
	return {}

func reluctant(profile: Dictionary) -> bool:
	var memories: Array = profile.get("community_memories",[])
	for index in range(memories.size()-1,-1,-1):
		var memory: Dictionary = memories[index]
		var key: String = memory.get("key","")
		if key.begins_with("quest:"): return false
		if key.begins_with("quest_failed:"): return state.now()-float(memory.at)<10080
	return false

func topic(profile: Dictionary) -> String:
	var memory := latest(profile)
	if not memory.is_empty(): return str(memory.key)
	var statuses: Dictionary = profile.get("life_statuses",{})
	for status in ["grief","illness","wound","nightmare"]:
		if statuses.has(status): return status+":"+str(statuses[status].get("started_at",0))
	if int(profile.get("life_hunger",0))>=50: return "hunger"
	if int(profile.get("money",0))<10: return "poverty"
	return "introduction"

func greeting(profile: Dictionary) -> String:
	if reluctant(profile): return "Geçen sefer de yardım edecektin. Bu kez söz değil, davranış görmek istiyorum."
	var memory := latest(profile)
	if not memory.is_empty():
		var key: String = memory.key
		if key.begins_with("business_open"): return "Dükkânı açabildim. Desteğini unutmadım; bir ara uğra."
		if key.begins_with("quest:"): return "Sözünü tuttun. Artık anlattıklarını daha dikkatli dinliyorum."
		if key.begins_with("aid_"): return "Zor günümde yardım ettin; bunu unutmadım."
	var statuses: Dictionary = profile.get("life_statuses",{})
	if statuses.has("grief"): return "Kaybımızdan sonra ev çok sessiz. Biraz yanımda kalır mısın?"
	if statuses.has("illness") or statuses.has("wound"): return "İş yapacak hâlim yok; önce şu ağrıdan kurtulmalıyım."
	if int(profile.get("life_hunger",0))>=50: return "Bugün doğru dürüst yemek yiyemedim."
	if int(profile.get("money",0))<10: return "Geçim derdindeyim. Önce işimi ve soframı düşünmem gerekiyor."
	match str(profile.get("belief_stance","")):
		"kuşkucu": return "Söylediklerini dinlerim ama sorularım da olacak."
		"araştırmacı": return "Bugün yeni bir şey öğrendin mi? Sebeplerini konuşalım."
		"bağımsız": return "Sohbet edebiliriz; kararlarımı kendim veririm."
	return "Hoş geldin. Bugün köyde neler olduğunu konuşalım."

func reward_key(profile: Dictionary, choice: String) -> String:
	return "conversation_topic:"+str(profile.uid)+":"+choice+":"+str(topic(profile).hash())

func fresh(profile: Dictionary, choice: String) -> bool:
	return not life.powers.data().cooldowns.has(reward_key(profile,choice))

func remember_topic(profile: Dictionary, choice: String) -> void:
	life.powers.data().cooldowns[reward_key(profile,choice)] = state.now()

func converse(identifier: int, choice: String) -> Dictionary:
	var person = npc(identifier)
	if not nearby(person) or busy() or choice not in ["listen","values","demand"]: return result(false,"Şu an konuşmak için uygun değil.")
	var key := "conversation_wait:"+str(person.data.uid)
	if float(life.powers.data().cooldowns.get(key,0))>state.now() or not fresh(person.data,choice): return result(false,"Bunu zaten konuştuk. Yeni bir şey olursa yeniden konuşalım.")
	var trust := 1 if reluctant(person.data) else 2
	var loyalty := 0
	var response := greeting(person.data)
	if choice=="values":
		trust = -1 if person.data.get("belief_stance","")=="kuşkucu" else 1
		trust += life.progression.affinity(person.data)
		loyalty = 0 if trust<0 else 1
		if not life.progression.faith().name.is_empty(): response += " "+str(life.progression.faith().name)+" öğretisini kendi düşüncelerimle tartacağım."
	elif choice=="demand":
		trust = -3
		loyalty = -2
		response = "Israr etmen beni yakınlaştırmıyor. Kararıma saygı göster."
	person.data.trust = clampi(int(person.data.trust)+trust,0,100)
	person.data.loyalty = clampi(int(person.data.get("loyalty",0))+loyalty,0,100)
	remember_topic(person.data,choice)
	life.powers.data().cooldowns[key] = state.now()+720
	person.say(response,5)
	return result(true,response+" · Güven %+d · Sadakat %+d" % [trust,loyalty])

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
