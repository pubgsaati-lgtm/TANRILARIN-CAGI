extends "res://scripts/life/LifeService.gd"

func data() -> Dictionary:
	if state.data.population.is_empty(): state.data.population = {"visitors":{},"serial":0,"last_day":int(floorf(state.now()/1440))}
	return state.data.population

func invite(job: String) -> Dictionary:
	if not life.community.data().enabled or data().visitors.size() >= 12: return result(false,"Yerleşim ekonomisi kapalı veya ziyaretçi kayıt sınırı dolu.")
	data().serial += 1
	var serial := int(data().serial)
	var identifier := "visitor_"+str(serial)
	data().visitors[identifier] = {"name":["Deniz","Aysel","Orhan","Narin","Kemal","Sevda"][serial%6]+" "+str(serial),"job":job,"region":state.data.region_id,"money":25,"expires":state.now()+4320,"status":"visiting"}
	return {"ok":true,"id":identifier,"reason":"İş arayan ziyaretçi handa konut bekliyor."}

func admit(identifier: String, home: String) -> Dictionary:
	var visitor: Dictionary = data().visitors.get(identifier,{})
	var property: Dictionary = state.data.properties.get(home,{})
	if visitor.get("status") != "visiting" or float(visitor.get("expires",0)) <= state.now() or visitor.get("region") != state.data.region_id: return result(false,"Ziyaretçi burada değil.")
	if property.get("region") != state.data.region_id or not property.get("built",false) or int(property.get("damage",0))>0 or not property.get("residents",[]).is_empty(): return result(false,"Boş ve yaşanabilir konut yok.")
	if game.villagers.size() >= 32 or int(visitor.money) < 5 or property.get("owners",[]).is_empty(): return result(false,"Nüfus, kira veya mülk sınırı.")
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
	visitor.status = "settled"
	visitor.resident_id = local_id
	if -1 in property.owners: game.coins += 5
	else:
		var owner: Dictionary = life.regions.profile(state.data.region_id,int(property.owners[0]))
		if not owner.is_empty(): owner.money = int(owner.get("money",0))+5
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
	if life.regions.people(state.data.region_id).size()<32 and data().visitors.size()<3:
		invite(["Terzi","Çiftçi","Marangoz"][today%3])
