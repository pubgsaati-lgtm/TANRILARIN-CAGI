extends "res://scripts/life/LifeService.gd"

func cast(identifier: String, target: Dictionary, confirmed: bool) -> Dictionary:
	if life.get("knowledge")!=null and not life.knowledge.knows(identifier): return life.knowledge.can_cast(identifier)
	var entry: Dictionary = catalog.entries.get(identifier,{})
	if entry.get("kind") != "effect" or busy(): return result(false,"Şimdi büyü yapılamıyor.")
	if "direct" not in entry.get("methods",["direct"]) or target.get("region",state.data.region_id) != state.data.region_id: return result(false,"Doğrudan uygulama için aynı köyde olmalısın.")
	var operation: String = entry.operation
	var person = npc(int(target.get("npc",-1)))
	var property: Dictionary = state.data.properties.get(target.get("property",""),{})
	if operation in ["heal","nightmare","assault"] and not nearby(person): return result(false,"Hedef kişiye yaklaş.")
	if operation in ["heal","nightmare","assault"] and not known(person): return result(false,"Önce hedef kişiyle tanış.")
	if operation == "heal" and not life.requests.describe(int(target.npc)).health: return result(false,"İyileştirilecek hastalık veya yara yok.")
	if operation == "fire":
		if not confirmed: return result(false,"Yangın kalıcı hasar verebilir; hedefi onayla.")
		if not life.properties.at_property(target.get("property","")) or not property.get("built",false) or property.has("burn_until"): return result(false,"Hedef ev uygun değil.")
	if operation in ["nightmare","assault"] and not confirmed: return result(false,"Hedefe zarar vermeyi onayla.")
	if game.mana < int(entry.mana): return result(false,"Mana yetersiz.")
	for item in entry.costs:
		if life.economy.count(item) < int(entry.costs[item]): return result(false,"Büyü malzemesi eksik.")
	game.mana -= int(entry.mana)
	for item in entry.costs: game.omens.rules.set_amount(item,life.economy.count(item)-int(entry.costs[item]))
	if randi_range(1,100) > int(entry.chance): return result(true,"Büyü başarısız oldu; malzemeler tüketildi.")
	return apply_effect(entry,target,state.now(),"player")

func apply_effect(entry: Dictionary, target: Dictionary, at: float, actor: String = "") -> Dictionary:
	var operation: String = entry.operation
	var region: String = target.get("region",state.data.region_id)
	var person = npc(int(target.get("npc",-1))) if region == state.data.region_id else null
	var profile: Dictionary = person.data if person != null else life.regions.profile(region,int(target.get("npc",-1)))
	var property: Dictionary = state.data.properties.get(target.get("property",""),{})
	if operation in ["heal","nightmare","assault"] and (profile.is_empty() or profile.get("dead",false) or life.leadership.represented(profile)): return result(false,"Hedef artık uygun değil.")
	if operation=="heal" and int(profile.get("hp",100))>=100 and not profile.get("life_statuses",{}).has("illness") and not profile.get("life_statuses",{}).has("wound") and not profile.get("life_statuses",{}).has("struck"): return result(false,"Hedefin şifaya ihtiyacı yok.")
	if operation == "fire" and (property.is_empty() or not property.get("built",false) or property.has("burn_until")): return result(false,"Ev artık uygun değil.")
	match operation:
		"heal":
			profile.get("life_statuses",{}).erase("illness")
			profile.get("life_statuses",{}).erase("wound")
			profile.get("life_statuses",{}).erase("struck")
			profile.hp = mini(100,int(profile.hp)+25+int(life.powers.value("ilahi")/10))
			profile.trust = mini(100,int(profile.trust)+5)
			if person != null: person.say("Acım hafifledi!",4)
			if person != null and actor=="player" and not game.inside_home and game.player.position.distance_to(person.position)<=80:
				life.social_life.witness_healing(person)
				life.narrative.on_help(person,"heal")
		"rain":
			state.data.receipts.rain_until = at+float(entry.duration)
			game.climate.set_rain_override(float(state.data.receipts.rain_until),state.now())
			game.omens.record_event("rain",{},state.now(),true)
		"nightmare":
			life.requests.add_status(profile,"nightmare",30,float(entry.duration))
			profile.life_statuses.nightmare.expires_at = at+float(entry.duration)
			profile.fear = mini(100,int(profile.get("fear",0))+15)
		"assault":
			profile.hp = maxi(1,int(profile.get("hp",100))-30-int(life.powers.value("cinni")/10))
			life.requests.add_status(profile,"wound",30,-1)
			life.requests.add_status(profile,"struck",40,360)
			profile.fear = mini(100,int(profile.get("fear",0))+20)
			if person != null: person.say("Yardım edin!",4)
		"fire":
			property.damage = 100
			property.burn_until = at+float(entry.duration)
			property.evacuation = {}
			for resident in property.residents:
				var inhabitant = npc(int(resident)) if region == state.data.region_id else null
				var resident_profile: Dictionary = inhabitant.data if inhabitant != null else life.regions.profile(region,int(resident))
				if resident_profile.is_empty() or resident_profile.get("dead",false): continue
				var location: Vector2 = inhabitant.position if inhabitant != null else point(resident_profile)
				var trapped: bool = resident_profile.get("inside",false) or location.distance_to(point(property)) < 65
				if life.leadership.represented(resident_profile):
					trapped=region==state.data.region_id and game.player.position.distance_to(point(property))<65
				property.evacuation[str(resident)] = {"trapped":trapped,"passive_escape":randi_range(1,100)>25}
				if inhabitant != null and not life.leadership.represented(resident_profile):
					if trapped: inhabitant.go_to(point(property)+Vector2(0,140),"life_escape")
					inhabitant.say("Yangın! Dışarı çıkın!",6)
				resident_profile.fear = mini(100,int(resident_profile.get("fear",0))+20)
	if operation in ["fire","assault","nightmare"]: life.operations.record_evidence(target,actor,at)
	life.powers.reward(operation,str(target.get("property",profile.get("uid",region))))
	life.events.dispatch(operation,str(target.get("property",profile.get("uid",region))),operation+":"+str(at)+":"+actor)
	if region == state.data.region_id:
		game.v07_fx.emit_spell(point(property) if operation == "fire" else (person.position if person != null else game.player.position),24)
		game._event("Etki: "+entry.name)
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
			var protagonist: bool=life.leadership.represented(profile)
			if protagonist:
				escaped=property.region!=state.data.region_id or game.player.position.distance_to(point(property))>80
				profile.hp=game.player_hp
			if escaped: continue
			profile.hp = maxi(0,int(profile.get("hp",100))-60)
			if protagonist: game.player_hp=int(profile.hp)
			life.requests.add_status(profile,"wound",60,-1)
			if int(profile.hp) == 0:
				profile.death_cause = "fire"
				if protagonist:
					game.game_over=true
					game.player.sermon_locked=true
					game._v07_update_death_screen()
				elif person != null: game._remove_dead_npc(person,true)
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
