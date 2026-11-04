extends "res://scripts/life/LifeService.gd"
## Session-only invitations and room projections; persistent NPC identity is untouched.
var doors: Dictionary = {}
var active_id := ""
var pending: Dictionary = {}
var invitations: Dictionary = {}
var elapsed := 0.0
var business_sync := 0.0
var room
var audio: AudioStreamPlayer

func setup(system) -> void:
	super.setup(system)
	room = preload("res://scripts/life/VillageVenueRoom.gd").new()
	room.visits = self
	game.ui.add_child(room)
	room.hide()
	audio = AudioStreamPlayer.new()
	game.add_child(audio)

func register_door(identifier: String, config: Dictionary) -> void:
	doors[identifier] = config.duplicate()

func sound(cue: String) -> void:
	if audio == null or DisplayServer.get_name()=="headless": return
	audio.stop()
	audio.stream = load("res://assets/audio/"+cue+".wav")
	audio.volume_db = -12
	audio.play()

func door_point(config: Dictionary) -> Vector2:
	return config.get("position",Vector2(float(config.get("x",0)),float(config.get("y",0))))

func candidates() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if game.inside_home: return found
	for identifier in doors:
		var door: Dictionary = doors[identifier]
		if door.get("region",state.data.region_id)!=state.data.region_id: continue
		var label := "İçeri gir" if door.get("kind") in ["shop","venue"] or float(invitations.get(identifier,0))>elapsed else "Kapıyı çal"
		if owned_property(door): label = "Evine gir"
		found.append({"id":identifier,"kind":"door","position":door_point(door),"label":door_label(door)+" · "+label})
	return found

func resident(door: Dictionary):
	return npc(int(door.get("resident_id",door.get("owner_id",-1))))

func shop_door(identifier: String) -> Dictionary:
	for door in doors.values():
		if door.get("kind")=="shop" and door.get("shop_id","")==identifier: return door
	return {}

func shop_access(identifier: String) -> Dictionary:
	var door := shop_door(identifier)
	if door.is_empty():
		var entry: Dictionary = catalog.entries.get(identifier,{})
		if entry.get("kind")!="shop": return result(false,"Dükkân bulunamadı.")
		var business: Dictionary = state.data.businesses.get(identifier,{})
		door = {"position":point(entry),"owner_id":int(business.get("owner",-1))}
	if state.data.businesses.has(identifier) and state.data.businesses[identifier].get("status","")!="open": return result(false,"Dükkân kapalı.")
	var hour := int(game.minute/60)%24
	if hour<int(door.get("opens",8)) or hour>=int(door.get("closes",19)): return result(false,"Dükkân kapalı · 08.00–19.00")
	if life.workplace_staff.data().shops.has(identifier):
		return result(true) if life.workplace_staff.seller(identifier)!=null else result(false,"Dükkân kapalı; yetkili sahibi veya çalışanı burada değil.")
	var owner = resident(door)
	if owner==null or owner.data.get("dead",false) or owner.data.get("inside",false) or owner.move_mode in ["attack","down","flee","dead"]: return result(false,"Dükkân sahibi şu anda burada değil.")
	if owner.data.has("business_id") and str(owner.data.business_id)!=identifier: return result(false,"Dükkân sahibi başka bir işletmeye geçti.")
	if owner.position.distance_to(door_point(door))>float(door.get("owner_radius",150)): return result(false,"Dükkân sahibi henüz iş yerine gelmedi.")
	return result(true)

func seller(identifier: String):
	if life.workplace_staff.data().shops.has(identifier): return life.workplace_staff.seller(identifier)
	return resident(shop_door(identifier))

func trade_access(identifier: String) -> bool:
	return not active_id.is_empty() and doors.get(active_id,{}).get("shop_id","")==identifier and shop_access(identifier).ok and room.actor_position.distance_to(room.keeper_position)<155

func interact(identifier: String) -> Dictionary:
	if not doors.has(identifier): return result(false,"Kapı bulunamadı.")
	if owned_property(doors[identifier]): return life.enter(str(doors[identifier].property_id))
	if doors[identifier].get("kind") in ["shop","venue"] or float(invitations.get(identifier,0))>elapsed: return enter(identifier)
	return knock(identifier)

func at_door(identifier: String) -> bool:
	return doors.has(identifier) and not game.inside_home and doors[identifier].get("region",state.data.region_id)==state.data.region_id and game.player.position.distance_to(door_point(doors[identifier]))<=90 and not busy()

func available_home(door: Dictionary) -> bool:
	var person = resident(door)
	return person!=null and not person.data.get("dead",false) and person.move_mode not in ["attack","down","flee","dead"] and person.data.get("inside",false) and person.position.distance_to(Vector2(float(person.data.get("home_x",-9999)),float(person.data.get("home_y",-9999))))<80

func knock(identifier: String) -> Dictionary:
	if not at_door(identifier): return result(false,"Kapıya yaklaşmalısın.")
	if pending.has(identifier): return result(false,"İçeriden cevap bekliyorsun…")
	sound("knock")
	pending[identifier] = elapsed+1.4
	return result(true,"Kapıyı çaldın. İçeriden cevap bekliyorsun…")

func home_answer(door: Dictionary) -> Dictionary:
	if not available_home(door): return result(false,"Yanıt gelmiyor; ev sahibi şu anda evde değil.")
	var person = resident(door)
	var profile: Dictionary = person.data
	var sleeping: bool = life.daily.phase(profile,game.minute)=="sleep"
	var speech := ""
	if not known(person):
		speech = "Kim olduğunuzu bilmiyorum. Bu saatte kapıyı açamam; gündüz dışarıda tanışalım." if sleeping else "Sizi tanımıyorum. Evime alamam; dışarıda karşılaştığımızda tanışalım."
	elif int(profile.get("hostility",0))>=30 or int(profile.get("anger",0))>=60:
		speech = "Şu an seni görmek istemiyorum. Lütfen kapımdan uzaklaş."
	elif profile.get("life_statuses",{}).has("illness") or profile.get("life_statuses",{}).has("grief"):
		speech = "Bugün iyi değilim; yalnız kalıp dinlenmeye ihtiyacım var. Başka zaman görüşelim."
	else:
		var threshold := 85 if sleeping else 30
		if profile.get("belief_stance","") in ["kuşkucu","bağımsız"]: threshold += 5
		if int(profile.get("trust",0))>=threshold:
			return {"ok":true,"reason":"Uyandırdın ama sesini tanıdım. Kısa bir süre için buyur; sonra dinleneceğim." if sleeping else "Sesini tanıdım. Buyur, biraz konuşabiliriz."}
		speech = "Uyuyordum. Bu saatte misafir alamam; gündüz gel lütfen." if sleeping else "Bugün evime misafir almak istemiyorum. Birbirimizi biraz daha tanıyalım."
	return life.personality.refuse(person,"door",speech)

func tick(delta: float) -> void:
	elapsed += delta
	business_sync += delta
	if business_sync>=2.0:
		business_sync = 0.0
		register_managed_shops()
	for identifier in pending.keys():
		if elapsed<float(pending[identifier]): continue
		pending.erase(identifier)
		if not at_door(identifier): continue
		var door: Dictionary = doors[identifier]
		var person = resident(door)
		var response := home_answer(door)
		var answer: String = response.reason
		if available_home(door):
			var speaker := str(person.data.name) if known(person) else "İçeriden bir ses"
			answer = speaker+": "+answer
			if response.ok:
				invitations[identifier] = elapsed+25.0
				sound("footstep")
			else: invitations.erase(identifier)
		if life.quick!=null:
			life.quick.clear(door_label(door))
			response.dialogue = answer
			life.quick.show_outcome(response)
			if float(invitations.get(identifier,0))>elapsed: life.quick.button("Davet üzerine içeri gir",func():
				var outcome: Dictionary = enter(identifier)
				if not outcome.ok: life.quick.feedback.text = outcome.reason)
			var property_id := str(door.get("property_id",""))
			if not property_id.is_empty(): life.quick.button("Mülk bilgileri",func(): life.quick.hide(); life.open("properties",{"property":property_id}))
			life.quick.button("Kapat",life.quick.hide)
	if not active_id.is_empty():
		var door: Dictionary = doors[active_id]
		if door.get("kind")=="shop" and not shop_access(str(door.shop_id)).ok:
			life.quick.hide()
			room.message = "Dükkân sahibi ayrıldı; alışveriş sona erdi."
			room.queue_redraw()

func enter(identifier: String) -> Dictionary:
	if not at_door(identifier): return result(false,"Kapıya yaklaşmalısın.")
	var door: Dictionary = doors[identifier]
	if door.get("kind")=="venue":
		var access: Dictionary = life.chapter.access(identifier)
		if not access.ok: return access
	elif door.get("kind")=="shop":
		var access := shop_access(str(door.shop_id))
		if not access.ok: return access
	else:
		if float(invitations.get(identifier,0))<=elapsed or not available_home(door): return result(false,"Önce ev sahibinin davetini bekle.")
		# A short-lived invitation includes the host's decision to wake up.
	active_id = identifier
	game.inside_home = true
	game.player.sermon_locked = true
	life.quick.hide()
	room.open(door)
	sound("bell" if door.get("kind")=="shop" else "footstep")
	return result(true,"İçeri girdin.")

func close() -> void:
	if active_id.is_empty(): return
	active_id = ""
	room.hide()
	life.quick.hide()
	if life.panel!=null: life.panel.hide()
	game.inside_home = false
	game.player.sermon_locked = game.sermon_step!=-1 or game.game_over
	sound("footstep")

func use_keeper() -> void:
	if active_id.is_empty(): return
	var door: Dictionary = doors[active_id]
	if door.get("kind")=="venue":
		life.chapter.nearest_use()
		return
	if room.actor_position.distance_to(room.keeper_position)>155:
		room.message = "Konuşmak için tezgâha yaklaş."
		return
	if door.get("kind")=="shop":
		var access := shop_access(str(door.shop_id))
		if access.ok: life.quick.shop(str(door.shop_id))
		else: room.message = access.reason
	else:
		var person = resident(door)
		if available_home(door): life.quick.person(int(person.data.id))
		else: room.message = "Ev sahibi dışarı çıktı."

func configure_region() -> void:
	close()
	doors.clear()
	pending.clear()
	invitations.clear()
	var region := str(state.data.region_id)
	var used: Array[int] = []
	var people: Array = game.villagers.duplicate()
	people.sort_custom(func(a,b): return int(a.data.id)<int(b.data.id))
	var definitions := [
		{"suffix":"butcher","name":"Kasap","job":"Avcı","position":Vector2(610,544)},
		{"suffix":"market","name":"Bakkal","job":"Tüccar","position":Vector2(2050,1126)},
		{"suffix":"smith","name":"Demirci","job":"Demirci","position":Vector2(922,460)}]
	for definition in definitions:
		definition.position=preload("res://scripts/life/WorldEditor.gd").native_point(region,{"butcher":"legacy_0","market":"legacy_7","smith":"legacy_1"}[definition.suffix],definition.position)
		var identifier := region+"."+str(definition.suffix)
		var saved: Dictionary = life.workplace_staff.data().shops.get(identifier,{})
		var owner = npc(int(saved.get("owner",-1))) if not saved.is_empty() else null
		for person in ([] if not saved.is_empty() else people):
			if default_owner_eligible(person) and int(person.data.id) not in used and str(person.data.get("job",""))==definition.job:
				owner = person
				break
		if owner==null and saved.is_empty():
			for person in people:
				if default_owner_eligible(person) and int(person.data.id) not in used:
					owner = person
					break
		var staffing: Dictionary = life.workplace_staff.register(identifier,region,int(owner.data.id) if owner!=null else -1,str(definition.suffix))
		if not catalog.entries.has(identifier):
			catalog.entries[identifier] = {"id":identifier,"kind":"shop","name":definition.name,"region":region,"x":definition.position.x,"y":definition.position.y,"goods":{"goods.tool":{"buy":8,"sell":3,"stock":6}}}
		catalog.entries[identifier].x = definition.position.x
		catalog.entries[identifier].y = definition.position.y
		catalog.entries[identifier].name = definition.name
		if not state.data.shops.has(identifier): state.data.shops[identifier] = {"day":-1,"stock":{}}
		if owner!=null and not owner.data.has("business_id"):
			used.append(int(owner.data.id))
			owner.data.work_x = definition.position.x
			owner.data.work_y = definition.position.y
		register_door(identifier,{"kind":"shop","shop_id":identifier,"name":definition.name,"region":region,"position":definition.position,"owner_id":int(staffing.owner)})
	register_managed_shops()
	life.chapter.configure()
	for person in people:
		var at := Vector2(float(person.data.get("home_x",0)),float(person.data.get("home_y",0)))
		var occupied := false
		for door in doors.values():
			if door_point(door).distance_to(at)<100: occupied = true
		if occupied: continue
		register_door(region+".visit."+str(person.data.id),{"kind":"home","name":str(person.data.name)+" · Ev","region":region,"position":at+Vector2(0,30),"resident_id":int(person.data.id),"property_id":nearest_property(at)})
	life.economy.restock(int(state.now()/1440))


func door_label(door: Dictionary) -> String:
	if door.get("kind")=="home" and not known(resident(door)): return "Köy evi"
	return str(door.get("name","Kapı"))



func default_owner_eligible(person) -> bool:
	if life.workplace_staff.has_contract(person.data) or person.data.get("dead",false) or person.data.has("business_id") or int(person.data.get("age",30))<18: return false
	for business in state.data.businesses.values():
		if business.get("region","")==state.data.region_id and int(business.get("owner",-1))==int(person.data.id): return false
	return true

func owner_shop(person) -> Dictionary:
	if person==null or person.data.get("dead",false): return {}
	var business_id := str(person.data.get("business_id",""))
	if not business_id.is_empty(): return doors.get(business_id,{})
	for door in doors.values():
		if door.get("kind")=="shop" and int(door.get("owner_id",-1))==int(person.data.id): return door
	return {}

func owned_property(door: Dictionary) -> bool:
	return -1 in state.data.properties.get(str(door.get("property_id","")),{}).get("owners",[])

func nearest_property(at: Vector2) -> String:
	var nearest := ""
	var distance := 100.0
	for identifier in state.data.properties:
		var property: Dictionary = state.data.properties[identifier]
		if property.get("region","")!=state.data.region_id or property.has("secret_parent"): continue
		var candidate := point(property).distance_to(at)
		if candidate<distance:
			distance = candidate
			nearest = identifier
	return nearest

func register_managed_shops() -> void:
	for identifier in state.data.businesses:
		var business: Dictionary = state.data.businesses[identifier]
		if business.get("region","")!=state.data.region_id or business.get("status","")!="open": continue
		var owner = npc(int(business.get("owner",-1)))
		var definition: Dictionary = business.get("definition",{})
		if definition.is_empty(): continue
		life.workplace_staff.register(identifier,str(business.region),int(business.owner),str(business.get("type","")),int(business.get("staff_capacity",-1)))
		register_door(identifier,{"kind":"shop","shop_id":identifier,"shop_type":str(business.get("type","")),"name":str(definition.get("name","Dükkân")),"region":state.data.region_id,"position":point(definition),"owner_id":int(business.owner)})
