extends "res://scripts/life/LifeService.gd"
## Stable ownership and paid staff share the existing region profiles and money.
const CAPACITY := {"tailor":3,"carpenter":3,"bakery":3,"smith":2,"grocer":2,"market":2,"butcher":2,"herbalist":2,"healer":2}
const JOBS := {"tailor":"Terzi","carpenter":"Marangoz","bakery":"Fırıncı","smith":"Demirci","grocer":"Tüccar","market":"Tüccar","butcher":"Kasap","herbalist":"Şifacı","healer":"Şifacı"}

func data() -> Dictionary:
	if not state.data.living.has("workplace_staff"): state.data.living.workplace_staff = {"version":1,"shops":{}}
	return state.data.living.workplace_staff

func register(identifier: String, region: String, owner_id: int, kind: String, capacity: int = -1) -> Dictionary:
	if not data().shops.has(identifier):
		data().shops[identifier] = {"region":region,"owner":owner_id,"type":kind,"capacity":int(CAPACITY.get(kind,2)) if capacity<0 else clampi(capacity,0,12),"workers":{}}
	elif capacity>=0:
		data().shops[identifier].capacity = clampi(capacity,0,12)
	return data().shops[identifier]

func contract(profile: Dictionary) -> String:
	var uid: String = str(profile.get("uid",str(state.data.region_id)+":"+str(int(profile.get("id",-1)))))
	for identifier in data().shops:
		var record: Dictionary = data().shops[identifier]
		if record.workers.has(str(int(profile.get("id",-1)))) and uid==str(record.region)+":"+str(int(profile.get("id",-1))): return identifier
	return ""

func is_employee(profile: Dictionary) -> bool:
	return not contract(profile).is_empty()

func has_contract(profile: Dictionary) -> bool:
	if is_employee(profile) or profile.has("business_id"): return true
	var uid: String = str(profile.get("uid",str(state.data.region_id)+":"+str(int(profile.get("id",-1)))))
	for record in data().shops.values():
		if uid==str(record.region)+":"+str(int(record.owner)): return true
	return false

func owner(identifier: String) -> Dictionary:
	var record: Dictionary = data().shops.get(identifier,{})
	if record.is_empty(): return {}
	return life.regions.profile(str(record.region),int(record.owner))

func active(identifier: String) -> bool:
	var record: Dictionary = data().shops.get(identifier,{})
	if record.is_empty(): return false
	var proprietor: Dictionary = owner(identifier)
	if proprietor.is_empty() or proprietor.get("dead",false): return false
	if proprietor.has("business_id") and str(proprietor.business_id)!=identifier: return false
	var business: Dictionary = state.data.businesses.get(identifier,{})
	if not business.is_empty() and int(business.get("owner",-1))!=int(record.owner): return false
	return business.get("status","open")=="open"

func hire(identifier: String, person_id: int) -> Dictionary:
	var record: Dictionary = data().shops.get(identifier,{})
	if record.is_empty() or not active(identifier): return result(false,"İşletme kapalı veya sahibi yok.")
	if record.workers.size()>=int(record.capacity): return result(false,"Açık çalışan pozisyonu yok.")
	var person: Dictionary = life.regions.profile(str(record.region),person_id)
	if person.is_empty() or person.get("dead",false) or int(person.get("age",26))<18 or has_contract(person) or person.get("employment","")!="unemployed": return result(false,"Yetişkin, işsiz ve başka sözleşmesi olmayan kişi gerekli.")
	if life.operations.reserved(str(person.get("uid",""))) or not str(person.get("community_role","")).is_empty() or str(person.get("task","Serbest"))!="Serbest": return result(false,"Kişinin başka görevi var.")
	record.workers[str(person_id)] = {"last_hour":int(floorf(state.now()/60)),"paid":0,"worked_hours":0,"arrears":0}
	person.employment = "employed"
	person.job = str(JOBS.get(record.type,person.get("job","Çalışan")))
	var entry: Dictionary = catalog.entries.get(identifier,{})
	person.work_x = entry.get("x",person.get("work_x",0))
	person.work_y = entry.get("y",person.get("work_y",0))
	person.work_units = 0
	person.effective_work = 0.0
	return result(true,"Çalışan işe başladı; mülkiyet değişmedi.")

func available(identifier: String, person) -> bool:
	if person==null or not active(identifier): return false
	var record: Dictionary = data().shops[identifier]
	if str(record.region)!=str(state.data.region_id): return false
	if int(person.data.id)!=int(record.owner) and not record.workers.has(str(int(person.data.id))): return false
	var hour: int = int(game.minute/60)%24
	var door: Dictionary = life.visits.shop_door(identifier)
	if hour<int(door.get("opens",8)) or hour>=int(door.get("closes",19)): return false
	if person.data.get("dead",false) or person.data.get("inside",false) or person.move_mode in ["attack","down","flee","dead","defend"] or int(person.data.get("attack_target",-1))!=-1: return false
	if person.data.get("life_statuses",{}).has("illness") or life.leadership.represented(person.data): return false
	if life.operations.reserved(str(person.data.get("uid",""))) or life.gatherings.reserved(int(person.data.id)) or life.escort.reserved(person.data): return false
	var at: Vector2 = life.visits.door_point(door) if not door.is_empty() else point(catalog.entries.get(identifier,{}))
	return person.position.distance_to(at)<=float(door.get("owner_radius",150))

func seller(identifier: String):
	var record: Dictionary = data().shops.get(identifier,{})
	if record.is_empty(): return null
	var proprietor = npc(int(record.owner))
	if available(identifier,proprietor): return proprietor
	for key in record.workers:
		var person = npc(int(key))
		if available(identifier,person): return person
	return null

func record_hour(person, clock_hour: int) -> void:
	var identifier: String = contract(person.data)
	if identifier.is_empty(): return
	var record: Dictionary = data().shops[identifier]
	var employment: Dictionary = record.workers[str(int(person.data.id))]
	var stamp: int = int(floorf(state.now()/1440))*24+clock_hour
	if stamp<=int(employment.last_hour): return
	employment.last_hour = stamp
	if clock_hour<8 or clock_hour>=19 or clock_hour!=int(game.minute/60)%24 or person.move_mode!="work" or not available(identifier,person): return
	if game.weather in ["Fırtına","Kar fırtınası"]: return
	employment.worked_hours += 1
	var proprietor: Dictionary = owner(identifier)
	# One worked hour costs one real coin. Unpaid hours are visible, never minted.
	var paid: int = mini(1,maxi(0,int(proprietor.get("money",0))))
	proprietor.money = int(proprietor.get("money",0))-paid
	person.data.money = int(person.data.get("money",0))+paid
	employment.paid += paid
	employment.arrears += 1-paid

func advance(_now: float) -> void:
	for identifier in data().shops:
		var record: Dictionary = data().shops[identifier]
		for key in record.workers.keys():
			var person: Dictionary = life.regions.profile(str(record.region),int(key))
			if person.is_empty() or person.get("dead",false) or not active(identifier):
				if not person.is_empty() and not person.get("dead",false): person.employment = "unemployed"
				record.workers.erase(key)
		if not active(identifier): continue
		for person in life.regions.people(str(record.region)):
			if record.workers.size()>=int(record.capacity): break
			if person.get("employment","")=="unemployed": hire(identifier,int(person.id))

func describe(identifier: String) -> String:
	var record: Dictionary = data().shops.get(identifier,{})
	if record.is_empty(): return "Personel kaydı yok."
	var proprietor: Dictionary = owner(identifier)
	var text: String = "Ana sahip: "+str(proprietor.get("name","Sahibi yok"))+"\nÇalışanlar: "
	var names: PackedStringArray = []
	for key in record.workers:
		var person: Dictionary = life.regions.profile(str(record.region),int(key))
		var employment: Dictionary = record.workers[key]
		names.append(str(person.get("name","Ayrılmış kişi"))+" (%d saat, %d altın ödendi%s)" % [int(employment.worked_hours),int(employment.paid),", ödenemeyen: %d" % int(employment.arrears) if int(employment.arrears)>0 else ""])
	text += ", ".join(names) if not names.is_empty() else "Henüz yok"
	text += "\nMesai: 08.00–19.00 · Açık pozisyon: %d / %d · Ücret: 1 altın / çalışılan saat" % [maxi(0,int(record.capacity)-record.workers.size()),int(record.capacity)]
	if not active(identifier): text += "\nKapalı: sahibi yok, ayrılmış veya işletme kapalı."
	elif seller(identifier)==null: text += "\nKapalı: mesai dışında veya yetkili personel burada değil."
	else: text += "\nAçık · Alışveriş için içeri girip satıcıya yaklaş."
	if int(proprietor.get("money",0))<=0: text += "\nİşverenin ücret ödeyecek parası yok."
	return text
