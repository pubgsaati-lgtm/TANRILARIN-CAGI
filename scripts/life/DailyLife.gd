extends "res://scripts/life/LifeService.gd"
const LABELS := {"leisure":"Köy kahvesinde dinleniyor","sleep":"Uyku","shelter":"Handa sığınıyor","breakfast":"Kahvaltı","work":"İş","seek_work":"İş arıyor","shopping":"Alışveriş","shopping_trip":"Dükkâna gidiyor","home":"Eve dönüş","hungry":"Yiyeceği yok","routine":"Günlük düzen"}

func phase(profile: Dictionary, minute: float) -> String:
	var hour := int(minute/60)%24
	if hour<7 or hour>=20: return "sleep"
	if hour<8: return "breakfast"
	if hour<17: return "seek_work" if profile.get("employment","employed")=="unemployed" else "work"
	if hour<19: return "shopping"
	return "home"

func consume_meal(profile: Dictionary, day: int) -> bool:
	if int(profile.get("daily_meal",-1))>=day: return false
	profile.daily_meal = day
	var stock: Dictionary = profile.get("personal_stock",{})
	for item in stock:
		var nutrition: int = int(catalog.entries.get(item,{}).get("nutrition",{}).get("hunger",0))
		if int(stock[item])<=0 or nutrition<=0: continue
		stock[item] -= 1
		profile.life_hunger = maxi(0,int(profile.get("life_hunger",0))-nutrition)
		profile.daily_action = "breakfast"
		return true
	profile.daily_action = "hungry"
	return false

func food_shop(region: String) -> String:
	for identifier in catalog.entries:
		var shop: Dictionary = catalog.entries[identifier]
		if shop.get("kind")!="shop" or shop.get("region")!=region: continue
		for item in shop.goods:
			if int(catalog.entries.get(item,{}).get("nutrition",{}).get("hunger",0))>0 and int(state.data.shops.get(identifier,{}).get("stock",{}).get(item,0))>0: return identifier
	return ""

func purchase(person, identifier: String) -> bool:
	var entry: Dictionary = catalog.entries.get(identifier,{})
	if entry.get("kind")!="shop" or entry.get("region")!=state.data.region_id or (not life.shop_customers.contains(person) and (not person.visible or person.position.distance_to(point(entry))>65)): return false
	if life.visits!=null and not life.visits.shop_access(identifier).ok: return false
	if not life.visits.shop_door(identifier).is_empty() and not life.shop_customers.contains_shop(person,identifier): return false
	var profile: Dictionary = person.data
	var day := int(state.now()/1440)
	if int(profile.get("daily_purchase",-1))>=day: return false
	var owner: Dictionary = {}
	if life.workplace_staff.data().shops.has(identifier):
		owner = life.workplace_staff.owner(identifier)
	elif entry.get("managed",false):
		owner = life.regions.profile(str(entry.region),int(state.data.businesses.get(identifier,{}).get("owner",-1)))
	if life.workplace_staff.data().shops.has(identifier) or entry.get("managed",false):
		if owner.is_empty() or owner.get("dead",false) or int(owner.id)==int(profile.id): return false
	for item in entry.goods:
		if int(catalog.entries.get(item,{}).get("nutrition",{}).get("hunger",0))<=0: continue
		var price := int(entry.goods[item].buy)
		var stock: Dictionary = state.data.shops.get(identifier,{}).get("stock",{})
		if int(stock.get(item,0))<=0 or int(profile.get("money",0))<price: continue
		if not profile.has("personal_stock"): profile.personal_stock = {}
		if int(profile.personal_stock.get(item,0))>=3: continue
		profile.money -= price
		if not owner.is_empty(): owner.money = int(owner.get("money",0))+price
		stock[item] -= 1
		profile.personal_stock[item] = int(profile.personal_stock.get(item,0))+1
		profile.daily_purchase = day
		profile.last_purchase = identifier+": "+item
		life.conversation_care.outcomes().purchase(profile,item,price)
		return true
	return false

func route(person) -> bool:
	if life.shop_customers.contains(person): return true
	if life.doctrine.route(person): return true
	if life.chapter.route(person): return true
	# Shopkeepers remain at their real counter through the evening shopping period.
	if life.visits != null:
		for door in life.visits.doors.values():
			if door.get("kind")=="shop" and (int(door.get("owner_id",-1))==int(person.data.id) or life.workplace_staff.contract(person.data)==str(door.get("shop_id",""))):
				var hour := int(game.minute/60)%24
				if hour>=int(door.get("opens",8)) and hour<int(door.get("closes",19)):
					person.data.daily_action = "work"
					person.go_to(life.visits.door_point(door),"work")
					return true
	if float(game.climate.get("wind"))*maxf(float(game.climate.get("rain")),float(game.climate.get("snowfall")))>=0.62: return false
	var profile: Dictionary = person.data
	var activity := phase(profile,game.minute)
	profile.daily_action = activity
	var home := Vector2(float(profile.home_x),float(profile.home_y))
	if activity=="breakfast":
		person.go_to(home+Vector2(0,45),"morning")
		if person.position.distance_to(home)<65: consume_meal(profile,int(state.now()/1440))
		return true
	if activity=="shopping":
		if maxi(int(profile.get("daily_purchase",-1)),int(profile.get("daily_shop_attempt",-1)))>=int(state.now()/1440): return life.leisure.route(person)
		var identifier := food_shop(state.data.region_id)
		if identifier.is_empty(): return false
		var door: Dictionary=life.visits.shop_door(identifier)
		if not door.is_empty():
			person.go_to(life.shop_customers.entrance(door),"market")
			profile.daily_action="shopping_trip"
			life.shop_customers.begin(person,identifier)
		else:
			person.go_to(point(catalog.entries[identifier]),"market")
			purchase(person,identifier)
		return true
	if activity=="seek_work":
		return life.leisure.route(person)
	return false

func advance(from: float, to: float) -> void:
	var first := int(floorf(from/1440))
	var last := int(floorf(to/1440))
	for region in ["karakuyu","sile"]:
		for profile in life.regions.people(region):
			if profile.get("dead",false) or life.leadership.represented(profile): continue
			for day in range(first,last+1):
				var breakfast := day*1440+7*60
				if breakfast>from and breakfast<=to:
					if int(profile.get("daily_metabolism",-1))<day:
						profile.daily_metabolism = day
						profile.life_hunger = mini(100,int(profile.get("life_hunger",0))+15)
					consume_meal(profile,day)
