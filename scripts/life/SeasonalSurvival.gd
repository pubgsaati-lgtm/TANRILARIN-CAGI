extends "res://scripts/life/LifeService.gd"
## Thermal exposure is separate from illness. Goods always come from existing stocks.
const SCHEMA = preload("res://scripts/life/SeasonalSurvivalSchema.gd")
const DEFAULTS := {"schema_version":1,"night_swing":5,"insulation_gain":10,"fire_gain":20,"clothing_gain":7,"cold_threshold":8,"warning_exposure":90,"lethal_exposure":600,"warning_grace_minutes":240,"fuel_minutes":360,"winter_food_extra":8,"summer_thirst_extra":12,"autumn_illness_percent":8,"preparation_days":3,"hardship_days":5,"summer_crop_percent":50}
const LIMITS := {"night_swing":[0,15],"insulation_gain":[0,30],"fire_gain":[1,40],"clothing_gain":[0,20],"cold_threshold":[-10,15],"warning_exposure":[30,300],"lethal_exposure":[400,3000],"warning_grace_minutes":[120,1440],"fuel_minutes":[60,1440],"winter_food_extra":[0,30],"summer_thirst_extra":[0,30],"autumn_illness_percent":[0,30],"preparation_days":[1,7],"hardship_days":[3,20],"summer_crop_percent":[10,100]}
var config: Dictionary = DEFAULTS.duplicate(true)
var error := ""
var panel
var skip_interrupted := false

func begin_time_advance() -> void:
	skip_interrupted = false

func initialize() -> void:
	if state.data.get("seasonal",{}).is_empty(): state.data.seasonal = SCHEMA.defaults(state.now())
	var path := "res://content/living/seasonal.json"
	if FileAccess.file_exists(path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary: apply_config(parsed)

func apply_config(candidate: Dictionary) -> bool:
	if candidate.get("schema_version")!=1: return false
	for key in LIMITS:
		if not SCHEMA.number(candidate.get(key),LIMITS[key][0],LIMITS[key][1]):
			error = "Mevsim ayarı geçersiz: "+key
			return false
	config = candidate.duplicate(true)
	error = ""
	return true

func data() -> Dictionary:
	if state.data.get("seasonal",{}).is_empty(): state.data.seasonal = SCHEMA.defaults(state.now())
	return state.data.seasonal

func record(profile: Dictionary) -> Dictionary:
	var uid: String = str(profile.get("uid",state.data.region_id+":"+str(profile.get("id",-1))))
	if not data().people.has(uid): data().people[uid] = SCHEMA.person()
	return data().people[uid]

func outdoor_temperature(at: float = -1.0) -> float:
	if at<0: at = state.now()
	# Climate owns the seasonal/cloud base; the circadian maximum is 15:00.
	return float(game.climate.temperature)+float(config.night_swing)*cos((fposmod(at,1440.0)-900.0)*TAU/1440.0)

func indoor_temperature(outdoor: float, property: Dictionary, heated: bool) -> float:
	if not property.get("built",false) or int(property.get("damage",0))>0: return outdoor
	var insulation: float = clampf(float(property.get("insulation",1.0)),0.0,2.0)
	return minf(maxf(24.0,outdoor),outdoor+float(config.insulation_gain)*insulation+(float(config.fire_gain) if heated else 0.0))

func expose(subject: Dictionary, temperature: float, precipitation: float, wind: float, clothing: float, minutes: float, now: float) -> bool:
	subject.wet = clampf(float(subject.wet)+minutes*(precipitation*0.004-(0.003 if temperature>8 else 0.0005)),0,1)
	var felt: float = temperature+clothing*(1.0-float(subject.wet)*0.65)-float(subject.wet)*5.0-wind*3.0
	subject.temperature = temperature
	var deficit: float = maxf(0,float(config.cold_threshold)-felt)
	subject.cold = clampf(float(subject.cold)+minutes*(deficit/8.0 if deficit>0 else -3.0),0,100000)
	if float(subject.cold)>=float(config.warning_exposure) and float(subject.warning_at)<0: subject.warning_at = now
	if float(subject.cold)<float(config.warning_exposure)*0.5: subject.warning_at = -1.0
	return float(subject.cold)>=float(config.lethal_exposure) and float(subject.warning_at)>=0 and now-float(subject.warning_at)>=float(config.warning_grace_minutes)

func resource_multiplier(resource: String, day: int) -> float:
	return float(config.summer_crop_percent)/100.0 if resource=="field" and posmod(day-1,360)>=90 and posmod(day-1,360)<180 else 1.0

func hud_text() -> String:
	return "%.0f °C · %s" % [outdoor_temperature(),"Üşüyorsun" if float(data().player.cold)>=float(config.warning_exposure) else game._season()]

func purchase(buyer: Dictionary, region: String, item: String, quantity: int) -> int:
	var bought := 0
	if int(buyer.get("age",26))<18: return 0
	for identifier in catalog.entries:
		var shop: Dictionary = catalog.entries[identifier]
		if shop.get("kind")!="shop" or shop.get("region")!=region or not shop.get("goods",{}).has(item): continue
		var owner: Dictionary = life.workplace_staff.owner(identifier)
		if owner.is_empty() and shop.get("managed",false): owner = life.regions.profile(region,int(state.data.businesses.get(identifier,{}).get("owner",-1)))
		# Unowned market receipts use a saved till, never disappear or credit player funds.
		if (life.workplace_staff.data().shops.has(identifier) or shop.get("managed",false)) and (owner.is_empty() or owner.get("dead",false)): continue
		if not owner.is_empty() and owner.get("uid")==buyer.get("uid"): continue
		var stock: Dictionary = state.data.shops.get(identifier,{}).get("stock",{})
		var price: int = maxi(1,int(shop.goods[item].buy))
		var amount: int = mini(quantity-bought,mini(int(stock.get(item,0)),int(buyer.get("money",0))/price))
		if amount<=0: continue
		buyer.money = int(buyer.get("money",0))-amount*price
		if not owner.is_empty(): owner.money = int(owner.get("money",0))+amount*price
		else: state.data.receipts["seasonal_till:"+identifier] = int(state.data.receipts.get("seasonal_till:"+identifier,0))+amount*price
		stock[item] -= amount
		if not buyer.has("personal_stock"): buyer.personal_stock = {}
		buyer.personal_stock[item] = int(buyer.personal_stock.get(item,0))+amount
		buyer.last_purchase = identifier+": "+item
		bought += amount
		if bought>=quantity: break
	return bought

func members(profile: Dictionary, region: String) -> Array:
	var family: Array = []
	for relative in life.regions.people(region):
		if relative.get("dead",false) or relative.has("moved_to"): continue
		if relative.get("uid")==profile.get("uid") or (not str(profile.get("household_id","")).is_empty() and relative.get("household_id")==profile.get("household_id")): family.append(relative)
	return family

func stocks(family: Array, item: String) -> int:
	var count := 0
	for relative in family: count += int(relative.get("personal_stock",{}).get(item,0))
	return count

func take_stock(family: Array, item: String) -> bool:
	for relative in family:
		var stock: Dictionary = relative.get("personal_stock",{})
		if int(stock.get(item,0))>0:
			stock[item] -= 1
			return true
	return false

func prepare(profile: Dictionary, region: String, season: String) -> void:
	var family: Array = members(profile,region)
	if family.is_empty(): return
	var buyer: Dictionary = family[0]
	for adult in family:
		if int(adult.get("age",26))>=18 and int(adult.get("money",0))>int(buyer.get("money",0)): buyer = adult
	var goals: Dictionary = {"food.bread":family.size()*int(config.preparation_days)}
	if season in ["Kış","Sonbahar"]:
		goals["goods.plank"] = int(config.preparation_days)*2
		goals["goods.cloth"] = family.size()
	if season=="Yaz": goals["food.water"] = family.size()*int(config.preparation_days)
	for item in goals:
		var missing: int = maxi(0,int(goals[item])-stocks(family,item))
		if missing>0: purchase(buyer,region,item,missing)

func dangerous_weather() -> bool:
	var precipitation: float = maxf(float(game.climate.rain),float(game.climate.snowfall))
	return precipitation>=0.70 or float(game.climate.wind)*precipitation>=0.45

func ensure_dormitories() -> void:
	for region in ["karakuyu","sile"]:
		var inn: Dictionary = state.data.properties.get(region+".native_han",{})
		if inn.is_empty() or not inn.get("owners",[]).is_empty(): continue
		inn.public_shelter = true
		inn.shelter_capacity = 8
		# A finite municipal starting stock; never replenish it every tick/load.
		if not inn.get("shelter_supplied",false):
			inn.shelter_supplied = true
			inn.shelter_fuel = 12
		if not inn.get("layout",[]).is_empty(): continue
		var items: Array = []
		for side in [280,1000]:
			for row in range(4):
				items.append({"type":0,"x":float(side),"y":235.0+row*95,"rotation":0})
		items.append_array([{"type":4,"x":640.0,"y":220.0,"rotation":0},{"type":3,"x":490.0,"y":330.0,"rotation":0},{"type":1,"x":780.0,"y":330.0,"rotation":0},{"type":7,"x":640.0,"y":450.0,"rotation":0},{"type":8,"x":830.0,"y":220.0,"rotation":0}])
		inn.layout = items
		inn.furnished = true
		inn.ready_preset = "village"

func vacancy(identifier: String, profile: Dictionary) -> bool:
	var property: Dictionary = state.data.properties.get(identifier,{})
	if not property.get("built",false) or int(property.get("damage",0))>0: return false
	if not property.get("public_shelter",false) and not property.get("public_access",false): return false
	var occupied: int = property.get("residents",[]).size()
	for uid in data().people:
		if uid!=str(profile.get("uid","")) and data().people[uid].shelter==identifier: occupied += 1
	return occupied<int(property.get("shelter_capacity",property.get("capacity",8)))

func guests() -> Array:
	var found: Array = []
	if not game.inside_home: return found
	for person in game.villagers:
		if person.data.get("dead",false) or person.data.get("shelter_venue","")!=life.home_id or not person.data.get("inside",false): continue
		var index: int = found.size()
		found.append({"id":int(person.data.id),"x":430.0+(index%4)*130.0,"y":420.0+floori(index/4.0)*85.0,"seated":false,"can_sit":true,"action":""})
	return found

func shelter(profile: Dictionary, region: String) -> String:
	var home: String = life.households.home_of(region,int(profile.id))
	var property: Dictionary = state.data.properties.get(home,{})
	if property.get("built",false) and int(property.get("damage",0))==0: return home
	# Emergency accommodation is free; it never transfers a deed or charges rent.
	var inn_id := region+".native_han"
	if vacancy(inn_id,profile): return inn_id
	# Ordinary rental remains an option when public accommodation is full.
	for identifier in state.data.properties:
		var candidate: Dictionary = state.data.properties[identifier]
		if candidate.get("region")!=region or not candidate.get("built",false) or int(candidate.get("damage",0))>0: continue
		if candidate.get("residents",[]).is_empty() and life.households.rent(identifier,region,int(profile.id)).ok: return identifier
		if candidate.get("building_kind","") not in ["han","mescit","tekke","dergah","village_house"]: continue
		# Private player buildings only offer shelter with explicit permission.
		if not candidate.get("public_access",false) and not candidate.get("public_shelter",false): continue
		if vacancy(identifier,profile): return identifier
	return ""

func heated(home: String, family: Array, now: float) -> bool:
	if home.is_empty(): return false
	if not data().homes.has(home): data().homes[home] = {"heated_until":0.0}
	if float(data().homes[home].heated_until)>now: return true
	var property: Dictionary = state.data.properties.get(home,{})
	if not property.get("layout",[]).any(func(item): return int(item.get("type",-1))==4): return false
	if property.get("public_shelter",false) and int(property.get("shelter_fuel",0))>0:
		property.shelter_fuel -= 1
		property.fire_lit = true
		data().homes[home].heated_until = now+float(config.fuel_minutes)
		return true
	if take_stock(family,"goods.plank") or take_stock(family,"wood"):
		data().homes[home].heated_until = now+float(config.fuel_minutes)
		return true
	# Only resident/owner authorized stores; no taking from an unrelated chest.
	for relative in family:
		if int(relative.id) not in property.get("owners",[]) and not (int(relative.id) in property.get("residents",[]) and property.get("resident_storage",false)): continue
		var depot: Dictionary = state.data.depots.get(home,{})
		for fuel in ["wood","goods.plank"]:
			if int(depot.get(fuel,0))>0:
				depot[fuel] -= 1
				data().homes[home].heated_until = now+float(config.fuel_minutes)
				return true
	return false

func request_help(profile: Dictionary, region: String, now: float) -> void:
	var subject: Dictionary = record(profile)
	if float(subject.aid_at)>=0 and now-float(subject.aid_at)<1440: return
	subject.aid_at = now
	life.community.remember(profile,"seasonal_aid:"+str(int(now/1440)),"Erzak veya yakacak bulamadım; komşulardan yardım istiyorum.",0)
	var family: Array = members(profile,region)
	for donor in life.regions.people(region):
		if donor.get("dead",false) or donor in family: continue
		for item in ["food.bread","goods.plank","food.water"]:
			var stock: Dictionary = donor.get("personal_stock",{})
			if int(stock.get(item,0))<=int(config.preparation_days)+1 or stocks(family,item)>0: continue
			stock[item] -= 1
			if not profile.has("personal_stock"): profile.personal_stock = {}
			profile.personal_stock[item] = int(profile.personal_stock.get(item,0))+1

func migration_ready(profile: Dictionary) -> bool:
	var subject: Dictionary = record(profile)
	return float(subject.aid_at)>=0 and float(subject.hardship)>=float(config.hardship_days)*1440

func route(person) -> bool:
	if person.data.get("dead",false) or life.leadership.represented(person.data): return false
	if person.move_mode in ["attack","down","flee","dead","defend"] or int(person.data.get("attack_target",-1))!=-1: return false
	var subject: Dictionary = record(person.data)
	var own_id: String = life.households.home_of(state.data.region_id,int(person.data.id))
	var residence: Dictionary = state.data.properties.get(own_id,{})
	var homeless: bool = not residence.get("built",false) or int(residence.get("damage",0))>0
	var night: bool = game.minute>=1200 or game.minute<420
	var needs_shelter: bool = dangerous_weather() or float(subject.cold)>=float(config.warning_exposure) or (homeless and night)
	if not needs_shelter:
		if person.data.has("shelter_venue"):
			person.data.inside = false
			person.visible = true
			person.move_mode = "routine"
			person.data.erase("shelter_venue")
			person.data.erase("shelter_door_x")
			person.data.erase("shelter_door_y")
			if homeless: subject.shelter = ""
		return false
	# Do not pull a participant out of an ongoing indoor ceremony.
	if life.funerals.reserved(person.data) or life.home_visitors.reserved(person.data) or life.property_links.reserved(person.data): return false
	if life.gatherings.reserved(int(person.data.id)) or life.operations.reserved(str(person.data.get("uid",""))) or life.escort.reserved(person.data): return false
	ensure_dormitories()
	var identifier: String = shelter(person.data,state.data.region_id)
	if identifier.is_empty(): return false
	subject.shelter = identifier
	var property: Dictionary = state.data.properties[identifier]
	var own_home: bool = int(person.data.id) in property.get("residents",[])
	if own_home:
		if person.data.has("shelter_venue"):
			person.data.inside = false
			person.visible = true
			for key in ["shelter_venue","shelter_door_x","shelter_door_y"]: person.data.erase(key)
		person.data.daily_action = "home"
		person.go_to(Vector2(float(person.data.home_x),float(person.data.home_y)),"home")
		return true
	if person.data.get("inside",false) and person.data.get("shelter_venue","")==identifier: return true
	var door: Vector2 = point(property)+Vector2(0,45)
	person.data.daily_action = "shelter"
	person.go_to(door,"life_shelter")
	if person.position.distance_to(door)<18:
		person.data.shelter_venue = identifier
		person.data.shelter_door_x = person.position.x
		person.data.shelter_door_y = person.position.y
		person._set_inside_home()
	return true

func advance(from: float, to: float) -> void:
	ensure_dormitories()
	# Check on simulation advances, not only the next hourly work schedule.
	for person in game.villagers: route(person)
	var start: float = maxf(from,float(data().last_at))
	if to<=start: return
	# Long skips resolve the final two hours, preserving a real warning/action window.
	var minutes: float = minf(120,to-start)
	data().last_at = to
	for identifier in data().homes:
		var property: Dictionary = state.data.properties.get(identifier,{})
		if property.get("public_shelter",false) and float(data().homes[identifier].heated_until)<=to: property.fire_lit = false
	var season: String = game._season()
	var day: int = int(to/1440)
	var outside: float = outdoor_temperature(to)
	var processed: Dictionary = {}
	for region in ["karakuyu","sile"]:
		for profile in life.regions.people(region):
			if profile.get("dead",false) or profile.has("moved_to") or life.leadership.represented(profile): continue
			var subject: Dictionary = record(profile)
			var family: Array = members(profile,region)
			var family_id: String = str(profile.get("household_id",profile.get("uid","")))
			if int(subject.last_day)<day:
				if not processed.has(family_id): prepare(profile,region,season); processed[family_id] = true
				subject.last_day = day
				if season=="Kış":
					profile.life_hunger = mini(100,int(profile.get("life_hunger",0))+int(config.winter_food_extra))
					if int(profile.life_hunger)>=15 and take_stock(family,"food.bread"): profile.life_hunger = maxi(0,int(profile.life_hunger)-15)
				if season=="Yaz" and not take_stock(family,"food.water"): subject.hardship = minf(100000,float(subject.hardship)+60)
				if season=="Sonbahar" and posmod(day*31+int(profile.id)*17,100)<int(config.autumn_illness_percent): life.requests.add_status(profile,"illness",25,2880)
			var home: String = shelter(profile,region)
			subject.shelter = home
			var property: Dictionary = state.data.properties.get(home,{})
			var owns_residence: bool = int(profile.id) in property.get("residents",[])
			var at_shelter: bool = false
			if region==state.data.region_id:
				var actor = npc(int(profile.id))
				at_shelter = actor!=null and actor.position.distance_to(point(property)+Vector2(0,45))<70 and bool(profile.get("inside",false)) and str(profile.get("shelter_venue",""))==home
			else: at_shelter = dangerous_weather() or float(subject.cold)>=float(config.warning_exposure)
			var indoors: bool = not home.is_empty() and ((owns_residence and profile.get("inside",false)) or at_shelter)
			var temperature: float = indoor_temperature(outside,property,indoor_temperature(outside,property,false)<12.0 and heated(home,family,to)) if indoors else outside
			var clothing: float = float(config.clothing_gain) if stocks(family,"goods.cloth")>=family.size() else 2.0
			var warned_before: bool = float(subject.warning_at)>=0
			var lethal: bool = expose(subject,temperature,0.0 if indoors else float(game.climate.rain),0.0 if indoors else float(game.climate.wind),clothing,minutes,to)
			if not warned_before and float(subject.warning_at)>=0:
				skip_interrupted = true
				if region==state.data.region_id: game._toast(str(profile.name)+" üşüyor: kuru giysi, yakacak ve barınak gerekiyor.")
			var shortage: bool = home.is_empty() or int(profile.get("money",0))<2 or int(profile.get("life_hunger",0))>=55 or float(subject.cold)>=float(config.warning_exposure)
			if shortage:
				subject.hardship = minf(100000,float(subject.hardship)+minf(to-start,1440))
				request_help(profile,region,to)
			else: subject.hardship = maxf(0,float(subject.hardship)-minutes*2)
			# At most one death per day; a time skip never wipes the settlement.
			if lethal and warned_before and (float(data().last_death)<0 or to-float(data().last_death)>=1440):
				skip_interrupted = true
				profile.death_cause = "hypothermia"
				profile.dead = true
				profile.follower = false
				data().last_death = to
				if region==state.data.region_id:
					var actor = npc(int(profile.id))
					if actor!=null: game._remove_dead_npc(actor,false)
	_player(minutes,to,outside)

func _player(minutes: float, now: float, outside: float) -> void:
	var subject: Dictionary = data().player
	var inside: bool = game.inside_home
	var home: Dictionary = state.data.properties.get(life.home_id,{"built":true,"damage":0})
	var temperature: float = indoor_temperature(outside,home,game.fire_lit) if inside else outside
	var clothing: float = float(config.clothing_gain) if life.economy.count("goods.cloth")>0 else 2.0
	var was_warned: bool = float(subject.warning_at)>=0
	var lethal: bool = expose(subject,temperature,0 if inside else float(game.climate.rain),0 if inside else float(game.climate.wind),clothing,minutes,now)
	if not was_warned and float(subject.warning_at)>=0:
		skip_interrupted = true
		game._toast("Üşüyorsun! İçeri gir, ocağı yak ve kuru giysi hazırla.")
	if game._season()=="Yaz" and not inside and state.data.needs.has("player"): state.data.needs.player.thirst = clampf(float(state.data.needs.player.thirst)+minutes/1440.0*float(config.summer_thirst_extra),0,100)
	if lethal:
		skip_interrupted = true
		# Preserve sub-HP exposure across frames and saves; never round every frame up.
		var accumulated: float = float(subject.get("cold_damage",0.0))+minutes/12.0
		var damage: int = floori(accumulated+0.00000001)
		subject.cold_damage = maxf(0.0,accumulated-damage)
		game.player_hp = maxi(0,game.player_hp-damage)
		if game.player_hp==0:
			game.game_over = true
			game.player.sermon_locked = true
			game._v07_update_death_screen()

func status_lines() -> Array[String]:
	var rows: Array[String] = ["%s · Dışarı %.1f °C · Bulunduğun yer %.1f °C" % [game._season(),outdoor_temperature(),float(data().player.temperature)],"Islaklık %%%d · Soğuk yükü %d / %d" % [int(float(data().player.wet)*100),int(data().player.cold),int(config.lethal_exposure)],"Kış: ek erzak ve yakacak · Yaz: su ihtiyacı · Sonbahar: ayrı hastalık riski"]
	var shown: Dictionary = {}
	for profile in life.regions.people(state.data.region_id):
		if profile.get("dead",false): continue
		var family_id: String = str(profile.get("household_id",profile.get("uid","")))
		if shown.has(family_id): continue
		shown[family_id] = true
		var subject: Dictionary = record(profile)
		var family: Array = members(profile,state.data.region_id)
		rows.append("%s ailesi · Erzak %d · Yakacak %d · Kumaş %d · %.1f °C · %s" % [str(profile.name),stocks(family,"food.bread"),stocks(family,"goods.plank")+stocks(family,"wood"),stocks(family,"goods.cloth"),float(subject.temperature),"Yardım arıyor" if float(subject.hardship)>0 else "Hazırlanıyor"])
	return rows

func open_panel() -> void:
	if panel==null or not is_instance_valid(panel):
		panel = preload("res://scripts/life/SeasonalSurvivalPanel.gd").new()
		panel.survival = self
		game.add_child(panel)
	panel.open()
