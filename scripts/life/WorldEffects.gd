extends "res://scripts/life/LifeService.gd"

func cast(identifier: String, target: Dictionary, confirmed: bool) -> Dictionary:
	var entry: Dictionary = catalog.entries.get(identifier,{})
	if entry.get("kind") != "effect" or busy(): return result(false,"Şimdi büyü yapılamıyor.")
	var operation: String = entry.operation
	var person = npc(int(target.get("npc",-1)))
	var property: Dictionary = state.data.properties.get(target.get("property",""),{})
	if operation in ["heal","nightmare"] and not nearby(person): return result(false,"Hedef kişiye yaklaş.")
	if operation == "heal" and not life.requests.describe(int(target.npc)).health: return result(false,"İyileştirilecek hastalık veya yara yok.")
	if operation == "fire":
		if not confirmed: return result(false,"Yangın kalıcı hasar verebilir; hedefi onayla.")
		if not life.properties.at_property(target.get("property","")) or not property.get("built",false) or property.has("burn_until"): return result(false,"Hedef ev uygun değil.")
	if operation == "nightmare" and not confirmed: return result(false,"Hedefe zarar vermeyi onayla.")
	if game.mana < int(entry.mana): return result(false,"Mana yetersiz.")
	for item in entry.costs:
		if life.economy.count(item) < int(entry.costs[item]): return result(false,"Büyü malzemesi eksik.")
	game.mana -= int(entry.mana)
	for item in entry.costs: game.omens.rules.set_amount(item,life.economy.count(item)-int(entry.costs[item]))
	if randi_range(1,100) > int(entry.chance): return result(true,"Büyü başarısız oldu; malzemeler tüketildi.")
	match operation:
		"heal":
			person.data.life_statuses.erase("illness")
			person.data.life_statuses.erase("wound")
			person.data.hp = mini(100,int(person.data.hp)+25)
			person.data.trust = mini(100,int(person.data.trust)+5)
			person.say("Acım hafifledi!",4)
		"rain":
			state.data.receipts.rain_until = state.now()+float(entry.duration)
			game.climate.set_rain_override(float(state.data.receipts.rain_until),state.now())
			game.omens.record_event("rain",{},state.now(),true)
		"nightmare":
			life.requests.add_status(person.data,"nightmare",30,float(entry.duration))
			person.data.fear = mini(100,int(person.data.get("fear",0))+15)
			person.data.loyalty = maxi(0,int(person.data.get("loyalty",0))-5)
		"fire":
			property.damage = 100
			property.burn_until = state.now()+float(entry.duration)
			property.evacuation = {}
			for resident in property.residents:
				var inhabitant = npc(int(resident))
				if inhabitant == null or inhabitant.data.get("dead",false): continue
				var trapped: bool = inhabitant.data.get("inside",false) or inhabitant.position.distance_to(point(property)) < 65
				property.evacuation[str(resident)] = {"trapped":trapped,"passive_escape":randi_range(1,100)>25}
				if trapped: inhabitant.go_to(point(property)+Vector2(0,140),"life_escape")
				inhabitant.say("Yangın! Dışarı çıkın!",6)
				inhabitant.data.fear = mini(100,int(inhabitant.data.get("fear",0))+20)
			game.suspicion = mini(100,game.suspicion+15)
	game.v07_fx.emit_spell(game.player.position,24)
	game._event("Büyü: "+entry.name)
	return result(true,"Büyü gerçekleşti: "+entry.name)

func advance(now: float) -> void:
	if float(state.data.receipts.get("rain_until",0)) > now: game.climate.rain = maxf(game.climate.rain,0.8)
	for identifier in state.data.properties:
		var property: Dictionary = state.data.properties[identifier]
		if not property.has("burn_until") or now < float(property.burn_until): continue
		property.erase("burn_until")
		for resident in property.get("evacuation",{}):
			var evacuation: Dictionary = property.evacuation[resident]
			if not evacuation.trapped: continue
			var person = npc(int(resident)) if property.region == state.data.region_id else null
			var profile: Dictionary = person.data if person != null else life.regions.profile(property.region,int(resident))
			if profile.is_empty() or profile.get("dead",false): continue
			var escaped: bool = person.position.distance_to(point(property)) > 80 if person != null else bool(evacuation.passive_escape)
			if escaped: continue
			profile.hp = maxi(0,int(profile.get("hp",100))-60)
			life.requests.add_status(profile,"wound",60,-1)
			if int(profile.hp) == 0:
				if person != null: game._remove_dead_npc(person,true)
				else:
					profile.dead = true
					profile.follower = false
				for relative in life.regions.people(property.region):
					if relative.get("household_id","") == profile.get("household_id","?") and not relative.get("dead",false): life.requests.add_status(relative,"grief",50,4320)
			else: life.requests.add_status(profile,"disability",20,-1)
		property.erase("evacuation")
		if property.region == state.data.region_id:
			for person in game.villagers:
				if int(person.data.id) in property.residents and person.move_mode == "life_escape": person.go_to(person.position,"routine")
		game._event(property.name+": yangın söndü; ev onarım bekliyor.")
