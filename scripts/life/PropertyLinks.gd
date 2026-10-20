extends "res://scripts/life/LifeService.gd"

func has_owner(property: Dictionary) -> bool:
	return -1 in property.get("owners",[]) or not owners(property).is_empty()

func owners(property: Dictionary) -> Array:
	var people: Array = []
	for identifier in property.get("owners",[]):
		if int(identifier)<0: continue
		var original: Dictionary = life.regions.profile(property.region,int(identifier))
		var person: Dictionary = life.operations.profile(str(original.get("uid","")))
		if not person.is_empty() and not person.get("dead",false) and person not in people: people.append(person)
	for uid in property.get("owner_uids",[]):
		var person: Dictionary = life.operations.profile(uid)
		if not person.is_empty() and not person.get("dead",false) and person not in people: people.append(person)
	return people

func pay(property: Dictionary, amount: int) -> void:
	if -1 in property.owners:
		game.coins += amount
		return
	var sellers: Array = owners(property)
	for index in range(sellers.size()):
		sellers[index].money = int(sellers[index].get("money",0))+int(amount/sellers.size())+(1 if index<amount%sellers.size() else 0)

func pack(identifier: String) -> Dictionary:
	var property: Dictionary = state.data.properties[identifier]
	var sellers: Array = owners(property)
	if sellers.is_empty(): return result(false,"Eşyaların teslim edileceği yaşayan sahip yok.")
	var destination := ""
	for other in state.data.properties:
		if other==identifier: continue
		var target: Dictionary = state.data.properties[other]
		if not target.built or int(target.damage)>0: continue
		for seller in sellers:
			if seller in owners(target): destination = other; break
		if not destination.is_empty(): break
	if destination.is_empty(): return result(false,"Eşyasız devir için satıcının sağlam ikinci konutu gerekli.")
	life.storage.initialize()
	var source: Dictionary = state.data.depots[identifier]
	var target: Dictionary = state.data.depots[destination]
	for item in source:
		if int(target.get(item,0))+int(source[item])>life.storage.MAX_QUANTITY: return result(false,"Hedef depo sayısal sınırı aşılıyor.")
	for item in source: target[item] = int(target.get(item,0))+int(source[item])
	source.clear()
	var recipient: Dictionary = state.data.properties[destination]
	if not recipient.has("packed_furniture"): recipient.packed_furniture = []
	recipient.packed_furniture.append_array(property.layout.duplicate(true))
	property.layout = []
	property.furnished = false
	property.fire_lit = false
	return result(true,"Eşyalar ve depo satıcının diğer konutuna taşındı.")

func jobs() -> Dictionary:
	var ledger: Dictionary = life.powers.data()
	if not ledger.has("hauling"): ledger.hauling = {}
	return ledger.hauling

func reserved(profile: Dictionary) -> bool:
	return jobs().has(str(profile.get("uid","")))

func order(actor: int, source: String, destination: String, item: String, quantity: int) -> Dictionary:
	var person = npc(actor)
	if person!=null and life.home_visitors.reserved(person.data): return result(false,"Mürit kapı ziyaretiyle meşgul.")
	if person==null or not nearby(person) or busy() or int(person.data.get("age",26))<18 or not person.data.get("follower",false) or reserved(person.data): return result(false,"Yakındaki yetişkin ve boşta müride teklif et.")
	if life.escort.reserved(person.data) or life.operations.reserved(str(person.data.uid)) or life.gatherings.reserved(actor): return result(false,"Müridin başka görevi var.")
	if source==destination or not life.storage.accessible(source,actor) or not life.storage.accessible(destination,actor): return result(false,"İki ayrı depoya da izin ver.")
	if not catalog.integer(quantity,1,100) or not game.omens.catalog.resource_exists(item,game.omens.catalog.entries) or item=="mana": return result(false,"1–100 fiziksel malzeme seç.")
	if int(state.data.depots.get(source,{}).get(item,0))<quantity: return result(false,"Kaynak depoda malzeme yetersiz.")
	jobs()[str(person.data.uid)] = {"source":source,"destination":destination,"item":item,"quantity":quantity,"stage":"pickup","cargo":0,"region":state.data.region_id,"started":int(state.now())}
	return result(true,"Mürit önce kaynak depoya, sonra teslimat yerine yürüyerek gidecek.")

func cancel(uid: String) -> Dictionary:
	if not jobs().has(uid): return result(false,"Taşıma görevi yok.")
	var job: Dictionary = jobs()[uid]
	var person: Dictionary = life.operations.profile(uid)
	if int(job.cargo)>0:
		if not person.has("personal_stock"): person.personal_stock = {}
		person.personal_stock[job.item] = int(person.personal_stock.get(job.item,0))+int(job.cargo)
	jobs().erase(uid)
	return result(true,"Görev sonlandı; taşınan eşya kişinin çantasında korunuyor.")

func tick() -> void:
	for uid in jobs().keys():
		var job: Dictionary = jobs()[uid]
		var profile: Dictionary = life.operations.profile(uid)
		if profile.is_empty(): continue
		if profile.get("dead",false) or state.now()>float(job.started)+1440:
			cancel(uid)
			continue
		if job.region!=state.data.region_id: continue
		var person = npc(int(profile.id))
		if person==null or person.move_mode in ["attack","flee","down"] or game.omens.reserved(person): continue
		var destination: String = job.source if job.stage=="pickup" else job.destination
		if not life.storage.accessible(destination,int(profile.id)):
			cancel(uid)
			continue
		var target: Vector2 = point(state.data.properties[destination])
		if person.position.distance_to(target)>40:
			if person.move_mode!="life_hauling" or person.destination.distance_to(target)>5: person.go_to(target,"life_hauling")
			continue
		var depot: Dictionary = state.data.depots[destination]
		if job.stage=="pickup":
			if int(depot.get(job.item,0))<int(job.quantity):
				cancel(uid)
				continue
			depot[job.item] -= int(job.quantity)
			job.cargo = int(job.quantity)
			job.stage = "deliver"
		else:
			if int(depot.get(job.item,0))+int(job.cargo)>life.storage.MAX_QUANTITY: continue
			depot[job.item] = int(depot.get(job.item,0))+int(job.cargo)
			job.cargo = 0
			life.events.dispatch("hauling",uid,uid+":"+str(job.started))
			jobs().erase(uid)
			person.go_to(person.position,"routine")
