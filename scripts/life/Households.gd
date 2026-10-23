extends "res://scripts/life/LifeService.gd"

func home_of(region: String, identifier: int) -> String:
	for key in state.data.properties:
		var property: Dictionary = state.data.properties[key]
		if property.region == region and identifier in property.residents: return key
	return ""

func pay_owner(property: Dictionary, amount: int) -> void:
	life.property_links.pay(property,amount)

func buy(identifier: String, region: String, buyer: int) -> Dictionary:
	if identifier.ends_with(".founder_home"): return result(false,"Kurucu konutu NPC satışına açık değil.")
	var property: Dictionary = state.data.properties.get(identifier,{})
	if property.has("estate_uid"): return result(false,"Tereke muhtarlıkta korunuyor.")
	var person: Dictionary = life.regions.profile(region,buyer)
	if int(person.get("age",26))<18: return result(false,"Çocuklar tapu işlemini kendi başlarına yapamaz.")
	if property.is_empty() or person.is_empty() or person.get("dead",false) or property.region != region or buyer in property.owners or int(property.price)<=0 or int(person.get("money",0))<int(property.price): return result(false,"Satılık mülk ve yeterli bütçe gerekli.")
	var price := int(property.price)
	person.money -= price
	pay_owner(property,price)
	property.history.append({"from":property.owners.duplicate(),"to":[buyer],"at":state.now(),"reason":"NPC satışı"})
	property.owners = [buyer]
	property.erase("owner_uids")
	property.erase("storage_members")
	property.erase("resident_storage")
	property.price = 0
	return result(true,"Satış bedeli ödendi; NPC tapusu devredildi.")

func rent(identifier: String, region: String, tenant: int) -> Dictionary:
	var property: Dictionary = state.data.properties.get(identifier,{})
	var person: Dictionary = life.regions.profile(region,tenant)
	if not property.is_empty() and not property.get("for_rent",-1 not in property.owners): return result(false,"Konut kiraya açık değil.")
	if int(person.get("age",26))<18: return result(false,"Çocuklar kira sözleşmesini kendi başlarına yapamaz.")
	if property.is_empty() or person.is_empty() or property.region != region or not property.built or int(property.damage)>0 or not property.residents.is_empty() or not life.property_links.has_owner(property) or int(person.money)<5: return result(false,"Boş konut ve ilk kira gerekli.")
	person.money -= 5
	pay_owner(property,5)
	move_residence(person,region,identifier)
	property.lease = {"tenant":tenant,"amount":5,"next":state.now()+43200,"arrears":0}
	return result(true,"Kira ödendi; aylık sözleşme başladı.")

func move_residence(person: Dictionary, region: String, identifier: String) -> void:
	var old := home_of(region,int(person.id))
	if not old.is_empty():
		state.data.properties[old].residents.erase(int(person.id))
		if int(state.data.properties[old].get("lease",{}).get("tenant",-1)) == int(person.id): state.data.properties[old].erase("lease")
	var property: Dictionary = state.data.properties[identifier]
	if int(person.id) not in property.residents: property.residents.append(int(person.id))
	person.residence = identifier
	person.home_x = property.x
	person.home_y = property.y

func migrate(household: String, source: String, destination: String) -> Dictionary:
	if source == destination or destination not in ["karakuyu","sile"] or game.inside_home or busy(): return result(false,"Göç şu an uygun değil.")
	life.operations.ensure_world()
	var members: Array = []
	for person in life.regions.people(source):
		if person.get("household_id","") == household and not person.get("dead",false):
			if person.has("business_id") or life.operations.reserved(str(person.get("uid",""))) or life.gatherings.reserved(int(person.id)) and source == state.data.region_id: return result(false,"Ailenin işi veya görevi sürüyor.")
			members.append(person)
	if members.is_empty() or life.regions.people(destination).size()+members.size()>32: return result(false,"Aile veya hedef nüfus sınırı uygun değil.")
	var vacant := ""
	for identifier in state.data.properties:
		var property: Dictionary = state.data.properties[identifier]
		if property.region == destination and property.built and int(property.damage)==0 and property.residents.is_empty() and life.property_links.has_owner(property) and property.get("for_rent",-1 not in property.owners):
			vacant = identifier
			break
	if vacant.is_empty() or int(members[0].get("money",0))<5: return result(false,"Hedef köyde boş ev veya kira bütçesi yok.")
	var current: String = state.data.region_id
	life.regions.capture_current()
	var target: Dictionary = state.data.properties[vacant]
	pay_owner(target,5)
	var new_ids: Array = []
	for original in members:
		var record: Dictionary = original.duplicate(true)
		var old_id := int(record.id)
		var old := home_of(source,old_id)
		if not old.is_empty(): state.data.properties[old].residents.erase(old_id)
		record.id = state.data.regions[destination].people.size()
		if new_ids.is_empty(): record.money -= 5
		record.residence = vacant
		record.home_x = target.x
		record.home_y = target.y
		record.x = target.x
		record.y = target.y
		record.inside = false
		record.attack_target = -1
		record.erase("gathering_venue")
		state.data.regions[destination].people.append(record)
		new_ids.append(int(record.id))
		var tombstone: Dictionary = state.data.regions[source].people[old_id]
		tombstone.dead = true
		tombstone.follower = false
		tombstone.moved_to = destination+":"+str(record.id)
	target.residents = new_ids
	target.lease = {"tenant":new_ids[0],"amount":5,"next":state.now()+43200,"arrears":0}
	state.data.households[household] = {"region":destination,"members":new_ids}
	life.regions.load_region(current)
	return result(true,"Aile birlikte taşındı; kalıcı kimlikleri, eşyaları ve anıları korundu.")

func advance(now: float) -> void:
	var today := int(floorf(now/1440))
	if today <= int(state.data.receipts.get("household_day",today-1)): return
	state.data.receipts.household_day = today
	for identifier in state.data.properties:
		var property: Dictionary = state.data.properties[identifier]
		if property.has("lease"):
			var lease: Dictionary = property.lease
			var tenant: Dictionary = life.regions.profile(property.region,int(lease.tenant))
			while now >= float(lease.next):
				lease.next += 43200
				if tenant.is_empty() or tenant.get("dead",false): break
				if int(tenant.money)>=int(lease.amount):
					tenant.money -= int(lease.amount)
					pay_owner(property,int(lease.amount))
				else:
					lease.arrears += int(lease.amount)
					life.community.remember(tenant,"rent_"+str(today),"Kira borcum birikti; başka konut arıyorum.",0)
	for region in ["karakuyu","sile"]:
		var distressed: Dictionary = {}
		for person in life.regions.people(region):
			if person.get("dead",false): continue
			for identifier in state.data.properties:
				var ready: Dictionary = state.data.properties[identifier]
				if ready.region == region and ready.built and ready.has("construction") and not ready.get("occupied_once",false) and int(ready.damage)==0 and int(person.id) in ready.owners and ready.residents.is_empty():
					ready.occupied_once = true
					for relative in life.regions.people(region):
						if not relative.get("dead",false) and relative.get("household_id","") == person.get("household_id","") and not str(person.get("household_id","")).is_empty(): move_residence(relative,region,identifier)
					break
			var home := home_of(region,int(person.id))
			var property: Dictionary = state.data.properties.get(home,{})
			if property.is_empty() or int(property.get("damage",0))>0 or int(person.get("money",0))<2:
				person.housing_distress = int(person.get("housing_distress",0))+1
				if life.get("seasonal")!=null: life.seasonal.request_help(person,region,now)
				if int(person.housing_distress)>=3 and (life.get("seasonal")==null or life.seasonal.migration_ready(person)): distressed[str(person.get("household_id",""))] = true
			else: person.housing_distress = 0
			if not property.is_empty() and property.built and int(property.damage)==0:
				if int(person.id) not in property.owners and int(person.money)>=60:
					var building := false
					for site in state.data.properties.values():
						if site.region == region and int(person.id) in site.owners and not site.built: building = true
					if not building:
						for site_id in state.data.properties:
							var site: Dictionary = state.data.properties[site_id]
							if site.region == region and not site.built and int(site.price)>0 and buy(site_id,region,int(person.id)).ok:
								life.construction.start(site_id,int(person.id))
								break
				if not property.furnished and int(person.money)>=9:
					person.money -= 9
					property.layout = life.housing.basic_layout()
					property.furnished = true
				elif property.furnished and property.layout.size()<6 and int(person.money)>=15:
					var kind := 7 if property.layout.size()==3 else (3 if property.layout.size()==4 else 2)
					var position := Vector2(590,390) if kind==7 else (Vector2(330,440) if kind==3 else Vector2(330,520))
					property.layout.append({"type":kind,"x":position.x,"y":position.y,"rotation":0})
					person.money -= 3
				continue
			for identifier in state.data.properties:
				var candidate: Dictionary = state.data.properties[identifier]
				if candidate.region != region: continue
				if int(person.id) in candidate.owners and not candidate.built:
					if not candidate.has("construction"): life.construction.start(identifier,int(person.id))
					break
				if candidate.built and candidate.residents.is_empty() and rent(identifier,region,int(person.id)).ok: break
				if not candidate.built and int(candidate.price)>0 and int(person.money)>=int(candidate.price)+20 and buy(identifier,region,int(person.id)).ok:
					life.construction.start(identifier,int(person.id))
					break
			for identifier in state.data.properties:
				var candidate: Dictionary = state.data.properties[identifier]
				if candidate.region == region and candidate.built and int(person.id) in candidate.owners and candidate.residents.is_empty(): move_residence(person,region,identifier); break
		for family in distressed:
			if not str(family).is_empty() and migrate(family,region,"sile" if region=="karakuyu" else "karakuyu").ok: break
