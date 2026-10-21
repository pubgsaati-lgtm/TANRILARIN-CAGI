extends "res://scripts/life/LifeService.gd"

func data() -> Dictionary:
	if state.data.population.is_empty(): state.data.population = {"visitors":{},"serial":0,"last_day":int(floorf(state.now()/1440))}
	return state.data.population

func invite(job: String, family_size: int = 1) -> Dictionary:
	if not life.community.data().enabled or data().visitors.size() >= 12: return result(false,"Yerleşim ekonomisi kapalı veya ziyaretçi kayıt sınırı dolu.")
	if family_size not in [1,2]: return result(false,"Bir kişi veya iki kişilik hane seç.")
	data().serial += 1
	var serial := int(data().serial)
	var identifier := "visitor_"+str(serial)
	var fallback := Vector2(1250.0,1460.0)
	var configured: Vector2 = preload("res://scripts/life/WorldEditor.gd").spawn_point(str(state.data.region_id),"visitor",fallback)
	# Apply the authored arrival point only when it is navigable in the live world.
	var arrival: Vector2 = fallback
	if game != null and game.world != null and game.world.nav_grid != null:
		var cell := Vector2i(int(configured.x/32.0),int(configured.y/32.0))
		if game.world.nav_grid.is_in_boundsv(cell) and not game.world.nav_grid.is_point_solid(cell):
			arrival = configured
	data().visitors[identifier] = {"name":["Deniz","Aysel","Orhan","Narin","Kemal","Sevda"][serial%6]+" "+str(serial),"job":job,"region":state.data.region_id,"money":25,"expires":state.now()+4320,"status":"visiting","family_size":family_size,"purpose":"iş arayan" if job != "Tüccar" else "tüccar","x":arrival.x,"y":arrival.y}
	return {"ok":true,"id":identifier,"reason":"İş arayan ziyaretçi handa konut bekliyor."}

func admit(identifier: String, home: String) -> Dictionary:
	var visitor: Dictionary = data().visitors.get(identifier,{})
	var property: Dictionary = state.data.properties.get(home,{})
	if visitor.get("status") != "visiting" or float(visitor.get("expires",0)) <= state.now() or visitor.get("region") != state.data.region_id: return result(false,"Ziyaretçi burada değil.")
	if property.get("region") != state.data.region_id or not property.get("built",false) or int(property.get("damage",0))>0 or not property.get("residents",[]).is_empty(): return result(false,"Boş ve yaşanabilir konut yok.")
	if game.villagers.size()+int(visitor.get("family_size",1)) > 32 or int(visitor.money) < 5 or not life.property_links.has_owner(property): return result(false,"Nüfus, kira veya mülk sınırı.")
	var local_id: int = game.villagers.size()
	var record: Dictionary = life.regions.templates[0].duplicate(true)
	record.merge({"id":local_id,"uid":str(state.data.region_id)+":"+str(local_id),"name":visitor.name,"job":visitor.job,"employment":"unemployed","money":int(visitor.money)-5,"follower":false,"loyalty":0,"trust":40,"interest":20,"dead":false,"inside":false,"x":float(property.x),"y":float(property.y),"home_x":float(property.x),"home_y":float(property.y),"residence":home,"household_id":str(state.data.region_id)+".family_new_"+str(local_id),"life_statuses":{},"life_hunger":0,"life_aid":0,"community_memories":[],"community_role":"","attack_target":-1},true)
	var person = load("res://scripts/Villager.gd").new()
	person.setup(record,local_id)
	person.set_path_solver(Callable(game.world,"find_route"))
	person.worked.connect(game._on_villager_worked)
	game.world.depth_root.add_child(person)
	game.villagers.append(person)
	game.initial_profiles.append(record.duplicate(true))
	game.society.ensure(person.data)
	property.residents.append(local_id)
	property.rent = 5
	property.lease = {"tenant":local_id,"amount":5,"next":state.now()+43200,"arrears":0}
	visitor.status = "settled"
	visitor.resident_id = local_id
	if int(visitor.get("family_size",1)) == 2:
		var partner: Dictionary = record.duplicate(true)
		partner.id = local_id+1
		partner.uid = str(state.data.region_id)+":"+str(local_id+1)
		partner.name = str(visitor.name)+" ailesi"
		partner.money = 10
		partner.social_links = {str(record.uid):"family"}
		record.social_links = {str(partner.uid):"family"}
		var relative = load("res://scripts/Villager.gd").new()
		relative.setup(partner,local_id+1)
		relative.set_path_solver(Callable(game.world,"find_route"))
		relative.worked.connect(game._on_villager_worked)
		game.world.depth_root.add_child(relative)
		game.villagers.append(relative)
		game.initial_profiles.append(partner.duplicate(true))
		game.society.ensure(relative.data)
		property.residents.append(local_id+1)
		person.data.partner_uid = str(relative.data.uid)
		relative.data.partner_uid = str(person.data.uid)
		person.data.birth_due = state.now()+int(life.tuning.config.family.birth_days)*1440
		for adult in [person,relative]:
			adult.data.age = 26
			adult.data.birth_day = int(state.now()/1440)-26*360
	state.data.households[str(record.household_id)] = {"region":state.data.region_id,"members":property.residents.duplicate()}
	life.households.pay_owner(property,5)
	life.regions.capture_current()
	return result(true,visitor.name+" eve yerleşti; 5 altın ilk kira ödendi.")

func advance(now: float) -> void:
	var today := int(floorf(now/1440))
	if today <= int(data().last_day): return
	data().last_day = today
	for visitor in data().visitors.values():
		if visitor.status == "visiting" and now >= float(visitor.expires): visitor.status = "departed"
	var remove: Array = []
	for identifier in data().visitors:
		if data().visitors[identifier].status != "visiting": remove.append(identifier)
	for identifier in remove: data().visitors.erase(identifier)
	var danger := 0
	for property in state.data.properties.values():
		if property.region == state.data.region_id and int(property.damage)>0: danger += 1
	for identifier in data().visitors.keys():
		var visitor: Dictionary = data().visitors[identifier]
		if visitor.region != state.data.region_id or visitor.status != "visiting": continue
		visitor.reason = "Güvenlik nedeniyle ayrılacağım." if danger>=3 else "İş ve boş konut arıyorum."
		if danger>=3:
			visitor.status = "departed"
			continue
		if visitor.get("purpose","") == "tüccar":
			life.settlement.supply_shop()
			continue
		if life.settlement.config.get("resources",{}).get(state.data.region_id,[]).is_empty(): continue
		for home in state.data.properties:
			var property: Dictionary = state.data.properties[home]
			if property.region == state.data.region_id and property.built and int(property.damage)==0 and property.residents.is_empty() and life.property_links.has_owner(property) and property.get("for_rent",-1 not in property.owners):
				if admit(identifier,home).ok: break
	if life.regions.people(state.data.region_id).size()<32 and data().visitors.size()<3:
		invite(["Terzi","Çiftçi","Marangoz","Tüccar"][today%4],2 if today%3 == 0 else 1)
