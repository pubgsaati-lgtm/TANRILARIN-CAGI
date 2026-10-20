extends "res://scripts/life/LifeService.gd"

func initialize_people() -> void:
	for person in game.villagers:
		if person.data.has("life_statuses"): continue
		person.data.life_statuses = {}
		person.data.life_hunger = 35 if int(person.data.id)%3 == 1 else 0
		person.data.life_aid = 0
		person.data.uid = str(state.data.region_id)+":"+str(int(person.data.id))
		if int(person.data.id) == 0: add_status(person.data,"illness",30,-1)
		if int(person.data.id) == 2: add_status(person.data,"wound",25,-1)

func add_status(profile: Dictionary, status_id: String, severity: int, duration: float) -> void:
	if not profile.has("life_statuses"): profile.life_statuses = {}
	profile.life_statuses[status_id] = {"severity":severity,"started_at":state.now(),"expires_at":state.now()+duration if duration >= 0 else -1.0}

func has_status(profile: Dictionary, status_id: String) -> bool:
	return profile.get("life_statuses",{}).has(status_id)

func describe(identifier: int) -> Dictionary:
	var person = npc(identifier)
	if person == null: return {}
	var target := 10
	for entry in catalog.entries.values():
		if entry.kind == "request" and entry.need == "money": target = maxi(target,int(entry.target))
	return {"money":maxi(0,target-int(person.data.money)),"food":int(person.data.get("life_hunger",0)),"health":has_status(person.data,"illness") or has_status(person.data,"wound"),"statuses":person.data.get("life_statuses",{})}

func aid(identifier: int, kind: String, amount: Variant) -> Dictionary:
	var person = npc(identifier)
	if not nearby(person) or not catalog.integer(amount,1,10000) or busy(): return result(false,"Kişiye yaklaş ve geçerli miktar seç.")
	var quantity := int(amount)
	var need: Dictionary = describe(identifier)
	if kind == "coins":
		if quantity > int(need.money) or quantity > game.coins: return result(false,"İhtiyaç veya altın sınırı aşıldı.")
		game.coins -= quantity
		person.data.money += quantity
	elif kind == "food.bread":
		if quantity > life.economy.count(kind) or quantity > int(ceil(float(need.food)/15.0)): return result(false,"Yiyecek veya ihtiyaç yetersiz.")
		game.omens.rules.set_amount(kind,life.economy.count(kind)-quantity)
		person.data.life_hunger = maxi(0,int(need.food)-15*quantity)
	else: return result(false,"Yardım türü desteklenmiyor.")
	var gain := mini(quantity,maxi(0,10-int(person.data.get("life_aid",0))))
	person.data.life_aid = int(person.data.get("life_aid",0))+gain
	person.data.trust = mini(100,int(person.data.trust)+gain)
	person.say("Yardımın için teşekkür ederim.",4)
	life.community.remember(person.data,"aid_"+str(game.day),"İhtiyacım olduğunda yardım etti.",0)
	life.powers.reward("aid",str(person.data.get("uid","")))
	life.events.dispatch("aid",str(person.data.get("uid","")),"aid:"+str(state.now())+":"+str(person.data.life_aid))
	return result(true,"Yardım ulaştı. Güven +%d" % gain)

func expire(profile: Dictionary, now: float) -> void:
	var statuses: Dictionary = profile.get("life_statuses",{})
	for identifier in statuses.keys():
		if float(statuses[identifier].expires_at) >= 0 and now >= float(statuses[identifier].expires_at): statuses.erase(identifier)
