extends "res://scripts/life/LifeService.gd"

var config: Dictionary = {}
var error := ""

func load_config() -> bool:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://content/settlement/config.json"))
	if not parsed is Dictionary or parsed.get("schema_version") != 1 or not parsed.get("businesses") is Dictionary or not parsed.get("resources") is Dictionary or not parsed.get("plots") is Array or not catalog.integer(parsed.get("population_per_shop"),1,1000):
		error = "Yerleşim tanımı geçersiz."
		return false
	for region in ["karakuyu","sile"]:
		if not parsed.resources.get(region) is Array: return false
	for plot in parsed.plots:
		if not plot is Array or plot.size() != 2 or not catalog.integer(plot[0],100,2350) or not catalog.integer(plot[1],100,1500): return false
	for kind in parsed.businesses:
		var definition = parsed.businesses[kind]
		if not definition is Dictionary or not definition.get("name") is String or not definition.get("resource") is String or not catalog.integer(definition.get("capital"),1,10000) or not definition.get("goods") is Dictionary: return false
		for item in definition.goods:
			var goods = definition.goods[item]
			if not goods is Dictionary or catalog.entries.get(item,{}).get("kind") != "item": return false
			if not catalog.integer(goods.get("buy"),1,10000) or not catalog.integer(goods.get("sell"),0,10000) or not catalog.integer(goods.get("stock"),1,1000) or goods.sell >= goods.buy: return false
	config = parsed
	return true

func initialize() -> void:
	if config.is_empty() and not load_config(): return
	life.operations.ensure_world()
	for identifier in catalog.entries.keys():
		if catalog.entries[identifier].get("managed",false) and not state.data.businesses.has(identifier): catalog.entries.erase(identifier)
	for identifier in state.data.businesses:
		var business: Dictionary = state.data.businesses[identifier]
		if business.get("status") == "open": catalog.entries[identifier] = business.definition.duplicate(true)

func fund(identifier: int, quantity: int) -> Dictionary:
	var person = npc(identifier)
	if not nearby(person) or busy() or quantity < 1 or quantity > game.coins: return result(false,"Kişiye yaklaş ve mevcut altının kadar yardım seç.")
	game.coins -= quantity
	person.data.money = int(person.data.get("money",0))+quantity
	person.data.business_aid = int(person.data.get("business_aid",0))+quantity
	life.community.remember(person.data,"business_funding","İş kurmam için bana sermaye verdi.",5)
	return result(true,"İş kurma yardımı verildi; dükkân hemen açılmaz.")

func propose(region: String, owner_id: int, kind: String, authored_site: Dictionary = {}, authored_door: Dictionary = {}) -> Dictionary:
	initialize()
	if config.is_empty() or not config.businesses.has(kind) or not life.community.data().enabled: return result(false,"Yerleşim ekonomisini etkinleştir.")
	var owner: Dictionary = life.regions.profile(region,owner_id)
	if int(owner.get("age",26))<18: return result(false,"İşletme açmak için yetişkin olmak gerekiyor.")
	if owner.is_empty() or owner.get("dead",false) or life.workplace_staff.has_contract(owner): return result(false,"İşletmeci uygun değil.")
	var definition: Dictionary = config.businesses[kind]
	if not definition.resource.is_empty() and definition.resource not in life.zones.resources(region): return result(false,"Bu köyde uygun doğal kaynak yok.")
	var population := 0
	for profile in life.regions.people(region):
		if not profile.get("dead",false): population += 1
	var limit := maxi(1,int(population/int(config.population_per_shop)))
	var count := 0
	var occupied: Array = []
	for business in state.data.businesses.values():
		if business.region != region: continue
		occupied.append(int(business.plot))
		if business.type == kind: count += 1
	if count >= limit: return result(false,"Bu dükkân türü için nüfus/talep sınırı dolu.")
	var plot_index := -1
	var coordinates: Array = []
	var plots: Array = life.districts.commercial(region)
	if not authored_site.is_empty():
		var intended: Vector2 = Vector2(float(authored_site.get("x",0)),float(authored_site.get("y",0)))
		if authored_site.get("service")!="shop" or str(authored_site.get("shop_kind",""))!=kind or int(authored_site.get("owner_id",-1))!=owner_id:
			return result(false,"Dükkân parselinin türü veya sahibi uyuşmuyor.")
		if not life.zones.permits_building(region,intended):
			return result(false,"Bu bölgede dükkân kurulamaz.")
		for business in state.data.businesses.values():
			var target: Dictionary = business.get("definition",{})
			if business.get("region","") == region and Vector2(float(business.get("building_x",target.get("x",-999))),float(business.get("building_y",target.get("y",-999)))).distance_to(intended)<100.0:
				return result(false,"Bu ticaret parseli zaten dolu.")
		plot_index = -2 - posmod(str(authored_site.get("id","")).hash(),1000000)
		var entrance: Dictionary = linked_shop_door(region,authored_site) if authored_door.is_empty() else authored_door
		coordinates = [float(entrance.get("x",intended.x)),float(entrance.get("y",intended.y))]
	else:
		for index in range(plots.size()):
			if index not in occupied and life.zones.permits_building(region,Vector2(plots[index][0],plots[index][1])):
				plot_index = index
				break
		if plot_index < 0: return result(false,"Boş ticaret parseli yok.")
		coordinates = plots[plot_index]
	if int(owner.get("money",0)) < int(definition.capital): return result(false,"İşletmecinin sermayesi yetersiz.")
	owner.money -= maxi(1,int(definition.capital)-10)
	var identifier := region+".business_"+str(owner_id)
	owner.business_id = identifier
	var shop := {"id":identifier,"kind":"shop","name":owner.name+" · "+definition.name,"region":region,"x":coordinates[0],"y":coordinates[1],"goods":definition.goods.duplicate(true),"managed":true}
	state.data.businesses[identifier] = {"region":region,"owner":owner_id,"type":kind,"plot":plot_index,"status":"construction","due":state.now()+1440,"started":state.now(),"definition":shop,"last_day":int(floorf(state.now()/1440)),"map_site":str(authored_site.get("id","")),"staff_capacity":int(authored_site.get("staff_capacity",preload("res://scripts/life/WorkplaceStaff.gd").CAPACITY.get(kind,2)))}
	if not authored_site.is_empty():
		state.data.businesses[identifier].building_x = float(authored_site.x)
		state.data.businesses[identifier].building_y = float(authored_site.y)
	return result(true,"Dükkân hazırlığı başladı; bir gün sürecek.")

func linked_shop_door(region: String, site: Dictionary, candidate: Dictionary = {}) -> Dictionary:
	var layout: Dictionary = preload("res://scripts/life/WorldEditor.gd").read_document() if candidate.is_empty() else candidate
	for entry in layout.get("regions",{}).get(region,[]):
		if entry.get("kind","")=="door" and str(entry.get("building_id",""))==str(site.get("id","")): return entry
	return site

func ensure_authored_shops(candidate: Dictionary = {}) -> int:
	if not life.community.data().enabled: return 0
	var layout: Dictionary = preload("res://scripts/life/WorldEditor.gd").read_document() if candidate.is_empty() else candidate
	if not preload("res://scripts/life/WorldEditor.gd").valid(layout): return 0
	var opened: int = 0
	for region in ["karakuyu","sile"]:
		for entry in layout.regions[region]:
			if entry.get("kind")!="building" or entry.get("service","decor")!="shop": continue
			var entrance: Dictionary = linked_shop_door(region,entry,layout)
			var owner_id: int = int(entry.get("owner_id",-1))
			var owner: Dictionary = life.regions.profile(region,owner_id)
			if owner.is_empty() or owner.get("dead",false): continue
			if owner.has("business_id"):
				var existing: Dictionary = state.data.businesses.get(str(owner.business_id),{})
				if str(existing.get("map_site",""))==str(entry.id) and int(existing.get("owner",-1))==owner_id and str(existing.get("type",""))==str(entry.get("shop_kind","")):
					if entry.has("staff_capacity"): existing.staff_capacity = int(entry.staff_capacity)
					existing.building_x = float(entry.x)
					existing.building_y = float(entry.y)
					existing.definition.x = float(entrance.x)
					existing.definition.y = float(entrance.y)
					if existing.status=="open":
						owner.work_x = float(entrance.x)
						owner.work_y = float(entrance.y)
						catalog.entries[str(owner.business_id)] = existing.definition.duplicate(true)
				continue
			if propose(region,owner_id,str(entry.get("shop_kind","")),entry,entrance).ok:
				opened += 1
	return opened

func advance(now: float) -> void:
	initialize()
	if config.is_empty(): return
	ensure_authored_shops()
	var target_day := int(floorf(now/1440))
	for identifier in state.data.businesses:
		var business: Dictionary = state.data.businesses[identifier]
		var owner: Dictionary = life.regions.profile(business.region,int(business.owner))
		if owner.is_empty() or owner.get("dead",false): continue
		if business.status == "construction" and now >= float(business.due):
			business.status = "open"
			business.last_day = int(floorf(float(business.due)/1440))-1
			catalog.entries[identifier] = business.definition.duplicate(true)
			state.data.shops[identifier] = {"day":-1,"stock":{}}
			owner.employment = "owner"
			owner.work_x = business.definition.x
			owner.work_y = business.definition.y
			var gratitude := "Dükkânımı açtım."
			if int(owner.get("business_aid",0)) > 0: gratitude = "Şeyhim, sayenizde dükkân açtık." if owner.get("follower",false) else "Yardımınız sayesinde dükkân açtım."
			life.community.remember(owner,"business_open",gratitude,5 if int(owner.get("business_aid",0))>0 else 0)
			game._event(owner.name+": "+gratitude)
			if int(owner.get("business_aid",0)) > 0: life.community.spread(owner.name+" liderin yardımıyla dükkân açmış.")
			if business.region == state.data.region_id:
				life.refresh_markers()
				life.visits.register_managed_shops()
		if business.status != "open": continue
		var shop: Dictionary = state.data.shops.get(identifier,{"day":-1,"stock":{}})
		for day in range(int(business.last_day)+1,target_day+1):
			for item in business.definition.goods:
				var goods: Dictionary = business.definition.goods[item]
				var cost := maxi(1,int(goods.sell))
				var produced := mini(4,mini(int(goods.stock)-int(shop.stock.get(item,0)),int(owner.money)/cost))
				var resource: String = life.supply.resource_for(business.type)
				if life.community.data().enabled and not life.supply.data().is_empty(): produced = mini(produced,life.supply.available(business.region,resource))
				produced = maxi(0,produced)
				owner.money -= produced*cost
				if life.community.data().enabled and not life.supply.data().is_empty():
					life.supply.take(business.region,resource,produced)
					life.supply.pay_producer(business.region,resource,produced*cost)
				shop.stock[item] = int(shop.stock.get(item,0))+produced
			life.supply.demand(identifier,business,shop,day)
			business.last_day = day
		shop.day = target_day
		state.data.shops[identifier] = shop
	if target_day > int(state.data.receipts.get("business_day",target_day)):
		state.data.receipts.business_day = target_day
		for region in ["karakuyu","sile"]:
			for profile in life.regions.people(region):
				if profile.get("dead",false) or profile.has("business_id") or (profile.get("employment","") != "unemployed" and int(profile.get("business_aid",0)) == 0): continue
				for kind in config.businesses:
					if int(profile.get("money",0)) < int(config.businesses[kind].capital): continue
					if propose(region,int(profile.id),kind).ok: break

func supply_shop() -> void:
	var identifier: String = str(state.data.region_id)+".supplies"
	if catalog.entries.has(identifier): return
	var goods: Dictionary = config.businesses.get("tailor",{}).get("goods",{}).duplicate(true)
	if goods.is_empty(): return
	var entry := {"id":identifier,"kind":"shop","name":"Gezgin Kumaşçı","region":state.data.region_id,"x":1510,"y":1045,"goods":goods}
	catalog.entries[identifier] = entry
	life.economy.restock(game.day)
	life.refresh_markers()

# New-world composition only. Existing native footprints are reused; loading a
# saved world restores its own business records and never invokes this method.
func seed_native_workplaces() -> void:
	if str(state.data.region_id)!="karakuyu" or not state.data.businesses.is_empty(): return
	if config.is_empty() and not load_config(): return
	for entry in [[3,"tailor",3],[6,"carpenter",4],[5,"herbalist",5]]:
		var owner_id: int = int(entry[0])
		var kind: String = str(entry[1])
		var owner: Dictionary = life.regions.profile("karakuyu",owner_id)
		var definition: Dictionary = config.businesses[kind]
		if owner.is_empty() or owner.get("dead",false) or int(owner.get("age",26))<18 or life.workplace_staff.has_contract(owner): continue
		if int(owner.get("money",0))<int(definition.capital): continue
		var at: Vector2 = game.world.native_house_positions[int(entry[2])]+Vector2(0,31)
		if game.world.find_route(Vector2(1250,900),at).is_empty(): continue
		var overlaps: bool = false
		for property in state.data.properties.values():
			if property.get("region","")=="karakuyu" and point(property).distance_to(at)<90: overlaps = true
		if overlaps: continue
		var identifier: String = "karakuyu.business_"+str(owner_id)
		owner.money = int(owner.money)-int(definition.capital)
		owner.business_id = identifier
		owner.employment = "owner"
		owner.work_x = at.x
		owner.work_y = at.y
		var shop: Dictionary = {"id":identifier,"kind":"shop","name":str(owner.name)+" · "+str(definition.name),"region":"karakuyu","x":at.x,"y":at.y,"goods":definition.goods.duplicate(true),"managed":true}
		var today: int = int(floorf(state.now()/1440))
		state.data.businesses[identifier] = {"region":"karakuyu","owner":owner_id,"type":kind,"plot":-100-int(entry[2]),"status":"open","due":state.now(),"started":state.now(),"definition":shop,"last_day":today,"staff_capacity":int(preload("res://scripts/life/WorkplaceStaff.gd").CAPACITY[kind]),"native_site":"legacy_"+str(entry[2])}
		catalog.entries[identifier] = shop.duplicate(true)
		var stock: Dictionary = {}
		for item in shop.goods:
			var cost: int = maxi(1,int(shop.goods[item].sell))
			var count: int = mini(2,int(owner.money)/cost)
			stock[item] = count
			owner.money -= count*cost
		state.data.shops[identifier] = {"day":today,"stock":stock}
