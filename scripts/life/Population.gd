extends "res://scripts/life/LifeService.gd"
# Controlled migration trial. Only authored Living zones permit NEW construction.
# Existing maplayout/ownership/visitors are never regenerated or overwritten.
const MIGRATION_PAUSED := false
const MAX_VISITING_FAMILIES := 2
# Existing job sites can offer only a few newcomer positions. A resident
# without a position keeps looking rather than receiving a fake wage.
const JOB_SLOTS := {"Marangoz":2,"Çiftçi":5,"Terzi":2,"Tüccar":2}

func data() -> Dictionary:
	if state.data.population.is_empty(): state.data.population = {"visitors":{},"serial":0,"last_day":int(floorf(state.now()/1440))}
	return state.data.population

func active_visitors() -> int:
	var total: int = 0
	for visitor in data().visitors.values():
		if visitor.get("status","")=="visiting" and str(visitor.get("region",""))==str(state.data.region_id): total += 1
	return total

func open_job_slots(region: String) -> Dictionary:
	var free: Dictionary = JOB_SLOTS.duplicate()
	for person in life.regions.people(region):
		if not person is Dictionary or bool(person.get("dead",false)): continue
		var job: String = str(person.get("job",""))
		if free.has(job) and str(person.get("employment","employed"))!="unemployed":
			free[job] = maxi(0,int(free[job])-1)
	return free

func _find_job(region: String, preferred: String) -> String:
	var free: Dictionary = open_job_slots(region)
	var choices: Array[String] = [preferred,"Çiftçi","Marangoz","Terzi","Tüccar"]
	for title in choices:
		if int(free.get(title,0))>0: return title
	return ""

# Existing residents get a daily second chance when a job vacancy appears.
# Older original NPC professions and player-assigned tasks remain untouched.
func _place_unemployed_residents() -> void:
	var region: String = str(state.data.region_id)
	for person in game.villagers:
		var record: Dictionary = person.data
		if int(record.get("id",-1))<10 or bool(record.get("dead",false)) or str(record.get("employment",""))!="unemployed": continue
		var matched: String = _find_job(region,str(record.get("job","")))
		if matched.is_empty(): continue
		var work: Vector2 = game.world.work_site(matched)
		record.job = matched
		record.employment = "employed"
		record.work_x = work.x
		record.work_y = work.y

func living_count(region: String) -> int:
	var document: Dictionary = preload("res://scripts/life/WorldEditor.gd").read_document()
	return int(document.get("housing_zones",{}).get(region,[]).size())

func invite(job: String, family_size: int = 1) -> Dictionary:
	if MIGRATION_PAUSED: return result(false,"Göç ve yeni yerleşim şimdilik duraklatıldı.")
	if active_visitors()>=MAX_VISITING_FAMILIES or data().visitors.size()>=96: return result(false,"Göçmen konuk sınırı dolu; öncekilerin yerleşmesini bekle.")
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
	data().visitors[identifier] = {"name":["Deniz","Aysel","Orhan","Narin","Kemal","Sevda"][serial%6]+" "+str(serial),"job":job,"region":state.data.region_id,"money":25,"expires":state.now()+4320,"arrival_at":state.now()+120,"status":"visiting","family_size":family_size,"gender":"female" if serial%2==1 else "male","purpose":"göçmen" if job != "Tüccar" else "tüccar","x":arrival.x,"y":arrival.y}
	return {"ok":true,"id":identifier,"reason":"Göçmen köy yoluna geldi; önce ev, sonra iş arayacak."}

# Every counted plot is already checked against authored Living, protected zones,
# roads, current property footprints and the live navigation grid.
# Missing/invalid maplayout produces an empty list, never fabricated parcels.
func residential_plots(region: String) -> Array[Vector2]:
	var available: Array[Vector2] = []
	var layout: Dictionary = preload("res://scripts/life/WorldEditor.gd").read_document()
	var zones: Array = layout.get("housing_zones",{}).get(region,[])
	for zone in zones:
		if not zone is Dictionary or zone.get("purpose","housing")!="housing": continue
		# A 200x200 drawing is useful for editing but too cramped for a
		# house, its doorway and separation from neighboring buildings.
		if float(zone.width)<240.0 or float(zone.height)<240.0: continue
		var left: int = int(ceil(float(zone.x)+90.0))
		var right: int = int(floor(float(zone.x)+float(zone.width)-90.0))
		var top: int = int(ceil(float(zone.y)+90.0))
		var bottom: int = int(floor(float(zone.y)+float(zone.height)-90.0))
		for y in range(top,bottom+1,190):
			for x in range(left,right+1,190):
				var position := Vector2(x,y)
				if not life.zones.permits_building(region,position,true): continue
				# A visitor cannot build where either the house or its door
				# cannot be reached in the loaded region.
				if game != null and game.world != null and game.world.nav_grid != null and region == state.data.region_id:
					var navigable: bool = true
					for point_to_test in [position, position+Vector2(0,48)]:
						var cell := Vector2i(int(point_to_test.x/32.0),int(point_to_test.y/32.0))
						if not game.world.nav_grid.is_in_boundsv(cell) or game.world.nav_grid.is_point_solid(cell):
							navigable = false
							break
					if not navigable: continue
				var separated: bool = true
				for earlier in available:
					if earlier.distance_to(position)<190.0:
						separated = false
						break
				if separated: available.append(position)
	return available

func living_capacity(region: String) -> Dictionary:
	var layout: Dictionary = preload("res://scripts/life/WorldEditor.gd").read_document()
	return {"zones":layout.get("housing_zones",{}).get(region,[]).size(),
		"free_plots":residential_plots(region).size()}

func _find_residential_plot(region: String) -> Vector2:
	var plots: Array[Vector2] = residential_plots(region)
	return plots[0] if not plots.is_empty() else Vector2(-1,-1)

func _begin_resident_home(visitor_id: String, visitor: Dictionary) -> bool:
	if MIGRATION_PAUSED: return false
	if visitor.get("building_site","")!="" or int(visitor.get("money",0)) < 20 or game.villagers.size()+int(visitor.get("family_size",1))>32: return false
	var region: String = str(visitor.region)
	var site: Vector2 = _find_residential_plot(region)
	if site.x<0:
		visitor.reason = "Living bölgesi bulunamadı veya uygun/yoldan erişilebilir boş arsa yok. Harita Studio’da Living kutusu çizip KAYDET."
		return false
	var identifier: String = region+".immigrant_house_"+visitor_id
	if state.data.properties.has(identifier): return false
	visitor.money = int(visitor.money)-8
	visitor.building_site = identifier
	visitor.expires = maxf(float(visitor.expires),state.now()+20160)
	# Uses the real four-stage Construction.advance worker/material lifecycle.
	state.data.properties[identifier] = {
		"name":str(visitor.name)+" evi","region":region,"x":site.x,"y":site.y,
		"owners":[],"residents":[],"layout":[],"furnished":false,"damage":0,"history":[],
		"price":0,"fire_lit":false,"built":false,"extra":true,"visual_from_map":false,
		"building_kind":"house","capacity":8,"auto_house_for_visitor":visitor_id,
		"build_stage":0,
		"construction":{"stage":0,"wood":0,"stone":0,"escrow":8,"next":state.now()+360,"owner":-2,"visitor_id":visitor_id,"status":"İşçi ve malzeme bekliyor"}
	}
	visitor.reason = "Living bölgesinde kendi evimi inşa ettiriyorum."
	life.refresh_markers()
	return true

func admit(identifier: String, home: String) -> Dictionary:
	if MIGRATION_PAUSED: return result(false,"Yeni köylü kabulü şimdilik duraklatıldı; ziyaretçi kaydı korundu.")
	var visitor: Dictionary = data().visitors.get(identifier,{})
	var property: Dictionary = state.data.properties.get(home,{})
	if visitor.get("status") != "visiting" or float(visitor.get("expires",0)) <= state.now() or visitor.get("region") != state.data.region_id: return result(false,"Ziyaretçi burada değil.")
	if property.get("region") != state.data.region_id or not property.get("built",false) or int(property.get("damage",0))>0 or not property.get("residents",[]).is_empty(): return result(false,"Boş ve yaşanabilir konut yok.")
	if property.get("building_kind","house")!="house": return result(false,"Ziyaretçiler yalnız konuta yerleşebilir; ibadethane ve işyeri konut değildir.")
	var owns_new_home: bool = str(property.get("auto_house_for_visitor",""))==identifier
	if not owns_new_home and not property.get("for_rent",false): return result(false,"Önce konut sahibi kira ilanını açmalı.")
	if game.villagers.size()+int(visitor.get("family_size",1)) > 32 or int(visitor.money) < (0 if owns_new_home else 5) or (not owns_new_home and not life.property_links.has_owner(property)): return result(false,"Nüfus, kira veya mülk sınırı.")
	var local_id: int = game.villagers.size()
	var record: Dictionary = life.regions.templates[0].duplicate(true)
	var accepted_job: String = _find_job(str(state.data.region_id),str(visitor.job))
	var workplace: Vector2 = game.world.work_site(accepted_job if not accepted_job.is_empty() else str(visitor.job))
	record.merge({"id":local_id,"uid":str(state.data.region_id)+":"+str(local_id),"name":visitor.name,"appearance_seed":str(visitor.get("appearance_seed",identifier)),"gender":str(visitor.get("gender","female" if int(identifier.trim_prefix("visitor_"))%2==1 else "male")),"job":accepted_job if not accepted_job.is_empty() else visitor.job,"employment":"employed" if not accepted_job.is_empty() else "unemployed","work_x":workplace.x,"work_y":workplace.y,"money":int(visitor.money)-(0 if owns_new_home else 5),"follower":false,"loyalty":0,"trust":40,"interest":20,"dead":false,"inside":false,"x":float(property.x)-24.0,"y":float(property.y)+46.0,"home_x":float(property.x),"home_y":float(property.y),"residence":home,"household_id":str(state.data.region_id)+".family_new_"+str(local_id),"life_statuses":{},"life_hunger":0,"life_aid":0,"community_memories":[],"community_role":"","attack_target":-1},true)
	var person = load("res://scripts/Villager.gd").new()
	person.setup(record,local_id)
	person.set_path_solver(Callable(game.world,"find_route"))
	person.worked.connect(game._on_villager_worked)
	game.world.depth_root.add_child(person)
	game.villagers.append(person)
	_assign_workplace_first(person)
	game.initial_profiles.append(record.duplicate(true))
	game.society.ensure(person.data)
	property.residents.append(local_id)
	if owns_new_home:
		property.owners = [local_id]
		property.history.append({"from":[],"to":[local_id],"at":state.now(),"reason":"Göçmen ailesi inşaatla mülkiyet kazandı"})
		property.erase("auto_house_for_visitor")
		property.builder_visitor = identifier
		property.rent = 0
		property.erase("lease")
	else:
		property.rent = 5
		property.lease = {"tenant":local_id,"amount":5,"next":state.now()+43200,"arrears":0}
	visitor.status = "settled"
	visitor.resident_id = local_id
	if int(visitor.get("family_size",1)) == 2:
		var partner: Dictionary = record.duplicate(true)
		partner.id = local_id+1
		partner.uid = str(state.data.region_id)+":"+str(local_id+1)
		partner.name = str(visitor.name)+" ailesi"
		# A partner must not inherit the lead visitor's visual/gender profile.
		partner.gender = "female" if str(record.gender)=="male" else "male"
		partner.appearance_seed = str(identifier)+":partner"
		partner.money = 10
		partner.x = float(property.x)+24.0
		partner.y = float(property.y)+46.0
		var partner_job: String = _find_job(str(state.data.region_id),"Çiftçi")
		partner.job = partner_job if not partner_job.is_empty() else "Çiftçi"
		var partner_work: Vector2 = game.world.work_site(str(partner.job))
		partner.work_x = partner_work.x
		partner.work_y = partner_work.y
		partner.employment = "employed" if not partner_job.is_empty() else "unemployed"
		partner.social_links = {str(record.uid):"family"}
		record.social_links = {str(partner.uid):"family"}
		person.data.social_links = record.social_links.duplicate(true)
		var relative = load("res://scripts/Villager.gd").new()
		relative.setup(partner,local_id+1)
		relative.set_path_solver(Callable(game.world,"find_route"))
		relative.worked.connect(game._on_villager_worked)
		game.world.depth_root.add_child(relative)
		game.villagers.append(relative)
		_assign_workplace_first(relative)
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
	if not owns_new_home: life.households.pay_owner(property,5)
	life.regions.capture_current()
	return result(true,visitor.name+(" kendi inşa ettirdiği eve taşındı." if owns_new_home else " eve yerleşti; 5 altın ilk kira ödendi."))

func advance(now: float) -> void:
	# Do not expire, settle or generate migrants during the pause.
	if MIGRATION_PAUSED: return
	var today := int(floorf(now/1440))
	# Let one real visitor arrive on the first game-time tick of this trial.
	# More families arrive at most once per subsequent day.
	var first_trial: bool = not bool(data().get("migration_trial_started",false))
	if first_trial:
		data().migration_trial_started = true
		if game.villagers.size()<32 and active_visitors()==0 and data().visitors.size()<96:
			invite("Marangoz",2)
	if today <= int(data().last_day) and not first_trial: return
	data().last_day = today
	for visitor in data().visitors.values():
		if visitor.status!="visiting" or now<float(visitor.expires): continue
		# No Living plot yet? Let the waiting guest remain at the inn while
		# the player draws/saves zones; do not discard the household.
		if not str(visitor.get("building_site","")).is_empty():
			visitor.expires = now+4320.0
			visitor.reason = "İnşaatı bitene kadar şantiyemi bekliyorum."
		elif living_count(str(visitor.region))==0:
			visitor.expires = now+4320.0
			visitor.reason = "Living alanı çizilip kaydedilmesini bekliyorum."
		else:
			visitor.status = "departed"
	# Settled/departed guest history stays in save; only active visitors consume slots.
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
		# The first automatic arrival must be visible in the village before
		# we silently rent a house or start a construction site. Manual
		# 'Yerleştir' remains available for explicit test actions.
		if now < float(visitor.get("arrival_at",0)):
			visitor.reason = "Köy yolundan hana doğru geliyorum."
			continue
		if visitor.get("purpose","") == "tüccar":
			life.settlement.supply_shop()
			continue
		if visitor.get("building_site","")!="":
			var own_plot: String = str(visitor.building_site)
			var property_site: Dictionary = state.data.properties.get(own_plot,{})
			if property_site.get("built",false):
				admit(identifier,own_plot)
			elif property_site.has("construction"):
				visitor.reason = "Şantiye: "+str(property_site.construction.get("status","İnşaat bekliyor"))
			else:
				visitor.reason = "Ev şantiyesi kayıtlı değil; kayıtları koruyarak kontrol gerekiyor."
			continue
		# Housing requires Living permissions and real construction supplies,
		# not ownership of a player-run settlement economy.
		for home in state.data.properties:
			var property: Dictionary = state.data.properties[home]
			if property.region == state.data.region_id and property.built and int(property.damage)==0 and property.residents.is_empty() and life.property_links.has_owner(property) and property.get("for_rent",false) and property.get("building_kind","house")=="house":
				if admit(identifier,home).ok: break
		if visitor.get("status","")=="visiting" and visitor.get("building_site","")=="":
			_begin_resident_home(identifier,visitor)
	_place_unemployed_residents()
	if not first_trial and life.regions.people(state.data.region_id).size()<32 and active_visitors()<MAX_VISITING_FAMILIES and data().visitors.size()<96:
		invite(["Terzi","Çiftçi","Marangoz","Tüccar"][today%4],2 if today%3 == 0 else 1)

# A new resident tries a concrete employer before retaining a generic job slot.
func _assign_workplace_first(person) -> void:
	var previous: String = str(person.data.get("employment","unemployed"))
	person.data.employment = "unemployed"
	for identifier in life.workplace_staff.data().shops:
		if str(life.workplace_staff.data().shops[identifier].region)!=str(state.data.region_id): continue
		if life.workplace_staff.hire(identifier,int(person.data.id)).ok: return
	person.data.employment = previous
