extends "res://scripts/life/LifeService.gd"

func initialize_region() -> void:
	var region: String = state.data.region_id
	for identifier in catalog.entries:
		var entry: Dictionary = catalog.entries[identifier]
		if entry.kind != "property" or entry.region != region or state.data.properties.has(identifier): continue
		state.data.properties[identifier] = {"name":entry.name,"region":region,"x":float(entry.x),"y":float(entry.y),"owners":entry.owners.duplicate(),"residents":entry.residents.duplicate(),"layout":[],"furnished":false,"damage":0,"history":[],"price":entry.get("price",0),"fire_lit":false,"built":entry.get("built",true),"extra":true}
	for person in game.villagers:
		if person.data.has("residence"): continue
		var identifier := region+".home_"+str(int(person.data.id))
		if not state.data.properties.has(identifier):
			state.data.properties[identifier] = {"name":str(person.data.name)+" Hanesi","region":region,"x":float(person.data.home_x),"y":float(person.data.home_y),"owners":[int(person.data.id)],"residents":[int(person.data.id)],"layout":[],"furnished":false,"damage":0,"history":[],"price":24 if int(person.data.id) == 4 else 0,"fire_lit":false,"built":true}
		person.data.household_id = region+".family_"+str(int(person.data.id)/2)
		if not state.data.households.has(person.data.household_id): state.data.households[person.data.household_id] = {"region":region,"members":[]}
		var members: Array = state.data.households[person.data.household_id].members
		if not members.has(int(person.data.id)): members.append(int(person.data.id))
	# Additional citizens are occupants of existing, already-owned homes.
	# Never clone a house, overwrite a title, or transfer ownership.
	for person in game.villagers:
		var identifier: int = int(person.data.get("id",-1))
		if identifier<10 or not person.data.has("residence"): continue
		var home: String = str(person.data.residence)
		var record: Dictionary = state.data.properties.get(home,{})
		if record.is_empty() or str(record.get("region",""))!=region: continue
		if not record.get("residents",[]).has(identifier): record.residents.append(identifier)
		var household: String = str(person.data.get("household_id",""))
		if household.is_empty(): continue
		if not state.data.households.has(household):
			state.data.households[household] = {"region":region,"members":[]}
		var members: Array = state.data.households[household].members
		if not members.has(identifier): members.append(identifier)
	var shared: String = region+".home_2"
	if state.data.properties.has(shared) and state.data.properties[shared].history.is_empty(): state.data.properties[shared].owners = [2,3]
	var plot := region+".plot"
	if not state.data.properties.has(plot): state.data.properties[plot] = {"name":"Yeni ev parseli","region":region,"x":1480.0,"y":1400.0,"owners":[-1],"residents":[],"layout":[],"furnished":false,"damage":0,"history":[],"price":0,"fire_lit":false,"built":false,"extra":true}
	var spare := region+".spare"
	if not state.data.properties.has(spare): state.data.properties[spare] = {"name":"Ahmet'in ikinci konutu" if region == "karakuyu" else "Selim'in ikinci konutu","region":region,"x":2110.0,"y":1220.0,"owners":[0],"residents":[],"layout":[],"furnished":false,"damage":0,"history":[],"price":0,"fire_lit":false,"built":true,"extra":true}
	if region == "karakuyu" and not state.data.properties.has("karakuyu.founder_home"):
		state.data.properties["karakuyu.founder_home"] = {"name":"Kurucunun evi","region":region,"x":game.home_pos.x,"y":game.home_pos.y+30,"owners":[-1] if game.home_owned else [],"residents":[],"layout":game.home_items.duplicate(true),"furnished":game.home_layout_started,"damage":0,"history":[],"price":12,"fire_lit":game.fire_lit,"built":game.home_owned}

func can_edit(identifier: String) -> bool:
	var property: Dictionary = state.data.properties.get(identifier,{})
	if property.get("region","")!=state.data.region_id or not property.get("built",false) or int(property.get("damage",0))>0: return false
	if -1 in property.get("owners",[]): return true
	return property.get("building_kind","") in ["dergah","tekke"] and life.career.rewards.has_key(identifier)

func can_enter(identifier: String) -> bool:
	if not life.visits.active_id.is_empty(): return false
	if state.data.properties.get(identifier,{}).has("secret_parent") and (not game.inside_home or life.home_id!=identifier): return false
	if identifier == "karakuyu.founder_home" and game.home_owned and state.data.region_id == "karakuyu":
		return int(state.data.properties.get(identifier,{}).get("damage",0)) == 0
	var property: Dictionary = state.data.properties.get(identifier,{})
	return property.get("region") == state.data.region_id and property.get("built",false) and (property.get("public_access",false) or -1 in property.get("owners",[]) or life.career.rewards.has_key(identifier)) and int(property.get("damage",0)) == 0

func at_property(identifier: String) -> bool:
	var property: Dictionary = state.data.properties.get(identifier,{})
	if property.has("secret_parent"): return false
	if property.is_empty() or property.region != state.data.region_id or game.inside_home or busy(): return false
	if point(property).distance_to(game.player.position) <= 85: return true
	for hotspot in game.world.get_meta("toolkit_doors",[]):
		if str(hotspot.id)==identifier and game.player.position.distance_to(hotspot.position)<=70:
			return true
	return false

func purchase(identifier: String, furnished: bool = true) -> Dictionary:
	if not at_property(identifier): return result(false,"Mülkün kapısına yaklaş.")
	var property: Dictionary = state.data.properties[identifier]
	if property.get("public_access",false): return result(false,"Burası halka açık bir mekân; satılık değil.")
	if property.has("estate_uid"): return result(false,"Sahipsiz tereke muhtarlıkta korunuyor; satılık değil.")
	var price := int(property.get("price",0))
	var furnishing_cost := 9 if furnished and property.layout.is_empty() else 0
	if price <= 0 or -1 in property.owners or game.coins < price+furnishing_cost: return result(false,"Satılık değil veya altın yetersiz; temel döşeme ayrıca 9 altın.")
	if not furnished:
		var packed: Dictionary = life.property_links.pack(identifier)
		if not packed.ok: return packed
	game.coins -= price+furnishing_cost
	life.property_links.pay(property,price)
	transfer_title(property,"satış")
	property.built = true
	property.pantry_migrated = true
	if furnishing_cost>0:
		property.layout = life.housing.basic_layout()
		property.furnished = true
	if identifier == "karakuyu.founder_home": game._v07_install_home()
	return result(true,"Tapu devredildi; sakinlerin oturma hakkı sürüyor.")

func transfer_title(property: Dictionary, reason: String) -> void:
	for person in life.property_links.owners(property):
		life.events.dispatch("property_transfer",str(person.uid),str(property.name)+":"+str(state.now())+":"+str(property.history.size()))
	property.history.append({"from":property.owners.duplicate(),"to":[-1],"at":state.now(),"reason":reason})
	property.owners = [-1]
	property.price = 0
	property.erase("owner_uids")
	property.erase("storage_members")
	property.erase("resident_storage")
	property.erase("offer")

func offer_donation(identifier: String, owner_id: int) -> Dictionary:
	if not at_property(identifier): return result(false,"Mülkün kapısına yaklaş.")
	var property: Dictionary = state.data.properties[identifier]
	if owner_id not in property.owners or -1 in property.owners: return result(false,"Sahibi değil.")
	for owner in property.owners:
		var person = npc(int(owner))
		if not nearby(person) or not known(person): return result(false,"Bağışı konuşmak için bütün sahiplerle tanışmalı ve yüz yüze gelmelisin. Kapalı kapıdan onay alınamaz.")
		if int(person.data.trust)<80: return life.personality.refuse(person,"donation","Evimi bağışlamak istemiyorum. Henüz aramızda böyle bir güven yok.")
		if person.move_mode=="work" or int(person.data.get("hostility",0))>=30 or life.daily.phase(person.data,game.minute)=="sleep":
			return life.personality.refuse(person,"donation","Evimi bağışlamak ciddi bir karar. Şu anda bunu konuşmaya uygun değilim; gündüz sakin bir zamanda konuşalım.")
		var alternative := false
		for other_id in state.data.properties:
			var other: Dictionary = state.data.properties[other_id]
			if other_id != identifier and other.region == property.region and owner in other.owners and other.built and int(other.damage) == 0: alternative = true
		if not alternative: return life.personality.refuse(person,"donation","Burası tek konutum. Evimi bağışlayıp barınaksız kalamam.")
	if not property.has("offer"): property.offer = identifier+":"+str(state.now())
	return {"ok":true,"reason":"Sahipler bağış teklif ediyor. Kabul etmek ayrı bir işlemdir.","offer_id":property.offer}

func accept_donation(identifier: String, offer_id: String, furnished: bool = true) -> Dictionary:
	if not state.data.properties.has(identifier) or state.data.properties[identifier].get("offer","") != offer_id or offer_id.is_empty(): return result(false,"Teklif geçersiz.")
	var property: Dictionary = state.data.properties[identifier]
	var validation := offer_donation(identifier,int(property.owners[0]))
	if not validation.ok: return validation
	if not furnished:
		var packed: Dictionary = life.property_links.pack(identifier)
		if not packed.ok: return packed
	transfer_title(property,"bağış")
	if not furnished: property.pantry_migrated = true
	return result(true,"Bağış kabul edildi; tapu kayda geçti.")

func build(identifier: String) -> Dictionary:
	if not at_property(identifier): return result(false,"Parsele yaklaş.")
	if life.community.data().enabled: return life.construction.start(identifier,-1)
	var property: Dictionary = state.data.properties[identifier]
	if property.built or property.has("due") or -1 not in property.owners or game.wood < 10 or game.stone < 5: return result(false,"Parsel uygun değil veya 10 odun / 5 taş eksik.")
	if not life.zones.permits_building(property.region,point(property),false,identifier): return result(false,"Korunan özel bölgeye inşaat yapılamaz.")
	game.wood -= 10
	game.stone -= 5
	property.started = state.now()
	property.build_stage = 0
	property.due = state.now()+1440.0
	return result(true,"İnşaat başladı; bir gün sonra hazır.")

func repair(identifier: String) -> Dictionary:
	if not at_property(identifier): return result(false,"Eve yaklaş.")
	var property: Dictionary = state.data.properties[identifier]
	if -1 not in property.owners or int(property.damage) == 0 or property.has("burn_until") or game.wood < 5 or game.stone < 2: return result(false,"Onarım uygun değil; 5 odun ve 2 taş gerekir.")
	game.wood -= 5
	game.stone -= 2
	property.damage = 0
	return result(true,"Ev onarıldı.")

func advance(now: float) -> void:
	for identifier in state.data.properties:
		var property: Dictionary = state.data.properties[identifier]
		if property.has("due"):
			property.build_stage = clampi(int((now-float(property.get("started",float(property.due)-1440)))/360),0,3)
		if property.has("due") and now >= float(property.due):
			property.erase("due")
			property.built = true
			game._event(property.name+": inşaat tamamlandı.")
			if property.region == state.data.region_id: life.refresh_markers()
