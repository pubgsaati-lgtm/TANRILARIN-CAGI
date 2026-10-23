extends "res://scripts/life/LifeService.gd"

const NODES := {"forest":{"x":2154,"y":388,"job":"Oduncu"},"stone":{"x":340,"y":430,"job":"Madenci"},"field":{"x":1500,"y":1450,"job":"Çiftçi"},"fish":{"x":2260,"y":1330,"job":"Balıkçı"}}

func data() -> Dictionary:
	return state.data.resource_economy

func advance(now: float) -> void:
	var today := int(floorf(now/1440))
	for region in life.zones.config.regions:
		if not data().has(region): data()[region] = {"day":today-1,"stock":{}}
		var depot: Dictionary = data()[region]
		if today <= int(depot.day): continue
		for day in range(int(depot.day)+1,today+1):
			for resource in life.zones.resources(region):
				var zone: Dictionary = life.zones.entries(region)[resource]
				var multiplier: float = life.seasonal.resource_multiplier(resource,day) if life.get("seasonal")!=null else 1.0
				depot.stock[resource] = mini(int(zone.capacity),int(depot.stock.get(resource,0))+int(float(zone.regrowth)*multiplier))
				for person in life.regions.people(region):
					if int(person.get("age",26))<18: continue
					if person.get("dead",false) or life.workplace_staff.has_contract(person): continue
					if person.get("job","") == NODES.get(resource,{}).get("job",""):
						person.employment = "producer"
						person.work_x = life.zones.center(region,resource).x
						person.work_y = life.zones.center(region,resource).y
			depot.day = day

func available(region: String, resource: String) -> int:
	if resource.is_empty(): return 100000
	if resource not in life.zones.resources(region): return 0
	return int(data().get(region,{}).get("stock",{}).get(resource,0))

func take(region: String, resource: String, count: int) -> void:
	if resource.is_empty() or count<=0: return
	data()[region].stock[resource] = maxi(0,available(region,resource)-count)

func resource_for(kind: String) -> String:
	return str(life.settlement.config.businesses.get(kind,{}).get("resource",""))

func demand(identifier: String, business: Dictionary, shop: Dictionary, day: int) -> void:
	if str(business.region)!=str(state.data.region_id) or not life.visits.shop_access(identifier).ok: return
	var owner: Dictionary = life.regions.profile(business.region,int(business.owner))
	for buyer in life.regions.people(business.region):
		if buyer.get("dead",false) or int(buyer.id) == int(business.owner): continue
		if int(buyer.get("daily_purchase",-1))>=day: continue
		for item in business.definition.goods:
			if not catalog.entries.get(item,{}).has("nutrition"): continue
			var price := int(business.definition.goods[item].buy)
			if int(shop.stock.get(item,0))<=0 or int(buyer.get("money",0))<price: continue
			if (int(buyer.id)+day)%3 != 0: break
			buyer.money -= price
			owner.money += price
			shop.stock[item] -= 1
			if int(buyer.get("life_hunger",0))==0:
				if not buyer.has("personal_stock"): buyer.personal_stock = {}
				buyer.personal_stock[item] = int(buyer.personal_stock.get(item,0))+1
			buyer.life_hunger = maxi(0,int(buyer.get("life_hunger",0))-15)
			buyer.last_purchase = identifier+": "+item
			buyer.daily_purchase = day
			break

func pay_producer(region: String, resource: String, amount: int) -> void:
	for person in life.regions.people(region):
		if not person.get("dead",false) and person.get("employment","") == "producer" and person.get("job","") == NODES.get(resource,{}).get("job",""):
			person.money = int(person.get("money",0))+amount
			return
