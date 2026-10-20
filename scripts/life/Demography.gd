extends "res://scripts/life/LifeService.gd"

func estates() -> Dictionary:
	var root: Dictionary = life.powers.data()
	if not root.has("estates"): root.estates = {}
	return root.estates

func advance(now: float) -> void:
	var today := int(floorf(now/1440))
	for region in catalog.entries:
		if catalog.entries[region].kind!="region": continue
		for profile in life.regions.people(region):
			if profile.has("moved_to"): continue
			if life.leadership.represented(profile) and not profile.get("dead",false):
				if not profile.has("birth_day"): profile.birth_day=today-int(profile.get("age",26))*360
				profile.age=maxi(0,int((today-int(profile.birth_day))/360))
				game.player_age=int(profile.age)
				if int(profile.age)>=int(life.tuning.config.family.old_age)+int(profile.id)%15:
					profile.death_cause="old_age"
					game.player_hp=0
					game.game_over=true
					game.player.sermon_locked=true
					game._v07_update_death_screen()
				else: continue
			if not profile.has("birth_day"): profile.birth_day = today-int(profile.get("age",26))*360
			if not profile.has("age"): profile.age = maxi(0,int((today-int(profile.birth_day))/360))
			if not profile.get("dead",false):
				profile.age = maxi(0,int((today-int(profile.birth_day))/360))
				if int(profile.age)<15: profile.follower = false
				if int(profile.age)<18: profile.work_units = 0
				if int(profile.age)>=int(life.tuning.config.family.old_age)+int(profile.id)%15:
					profile.death_cause = "old_age"
					profile.dead = true
					profile.follower = false
					if region==state.data.region_id: game._remove_dead_npc(npc(int(profile.id)),false)
			if profile.get("dead",false):
				if life.property_links.reserved(profile): life.property_links.cancel(str(profile.get("uid","")))
				settle(profile,region)
			elif int(profile.age)<18: guardian(profile,region)
			if region==state.data.region_id:
				var person = npc(int(profile.id))
				if person!=null: person.sprite.scale = Vector2.ONE*(0.65 if int(profile.age)<15 else 1.0)
			if profile.has("birth_due") and float(profile.birth_due)<=now: deliver(profile,region,now)

func deliver(parent: Dictionary, region: String, now: float) -> Dictionary:
	if not parent.has("birth_due") or float(parent.birth_due)>now or parent.get("dead",false) or int(parent.get("age",26))<18: return result(false,"Doğum koşulları hazır değil.")
	var partner: Dictionary = life.operations.profile(str(parent.get("partner_uid","")))
	if partner.is_empty() or partner.get("dead",false) or int(partner.get("age",26))<18 or partner.get("partner_uid","")!=parent.get("uid",""): return result(false,"Ebeveyn kaydı uygun değil.")
	var local_partner: Dictionary = life.regions.profile(region,int(partner.id))
	if local_partner.get("uid","")!=partner.get("uid","") or local_partner.has("moved_to"): return result(false,"Ebeveynler aynı köyde yaşamalı.")
	var home: String = life.households.home_of(region,int(parent.id))
	var property: Dictionary = state.data.properties.get(home,{})
	if property.is_empty() or not property.built or int(property.damage)>0 or int(partner.id) not in property.residents or property.residents.size()>=int(property.get("capacity",8)): return result(false,"Güvenli aile konutu gerekiyor.")
	var records: Array = life.regions.people(region)
	if records.size()>=32: return result(false,"Köyün kayıt kapasitesi dolu.")
	var local_id := records.size()
	var child: Dictionary = life.regions.templates[0].duplicate(true)
	child.merge({"id":local_id,"uid":region+":"+str(local_id),"name":str(parent.name)+" ailesinin çocuğu "+str(local_id),"age":0,"birth_day":int(now/1440),"parents":[str(parent.uid),str(partner.uid)],"guardian_uid":str(parent.uid),"money":0,"income":0,"job":"Çocuk","employment":"child","work_units":0,"follower":false,"loyalty":0,"trust":50,"interest":10,"dead":false,"inside":false,"hp":100,"attack_target":-1,"lethal":false,"residence":home,"household_id":parent.get("household_id",region+".family_"+str(parent.id)),"home_x":property.x,"home_y":property.y,"x":property.x,"y":property.y,"life_statuses":{},"life_hunger":0,"life_aid":0,"personal_stock":{},"community_memories":[],"community_role":"","education":{}},true)
	for field in ["partner_uid","birth_due","moved_to","business_id","uniform","escort_mode","escort_region","death_cause"]: child.erase(field)
	parent.erase("birth_due")
	parent.last_birth_day = int(now/1440)
	property.residents.append(local_id)
	if not state.data.households.has(str(child.household_id)): state.data.households[str(child.household_id)] = {"region":region,"members":[]}
	state.data.households[str(child.household_id)].members.append(local_id)
	if region==state.data.region_id:
		var person = load("res://scripts/Villager.gd").new()
		person.setup(child,local_id)
		person.set_path_solver(Callable(game.world,"find_route"))
		person.worked.connect(game._on_villager_worked)
		game.world.depth_root.add_child(person)
		person.sprite.scale = Vector2.ONE*0.65
		game.villagers.append(person)
		game.initial_profiles.append(child.duplicate(true))
		game.society.ensure(person.data)
	else:
		state.data.regions[region].people.append(child)
	game._event(str(parent.name)+" ailesinde bir çocuk doğdu.")
	return result(true,"Çocuk aileye ve köy kaydına eklendi.")

func guardian(child: Dictionary, region: String) -> void:
	var chosen := ""
	for adult in life.regions.people(region):
		if adult.get("dead",false) or int(adult.get("age",26))<18: continue
		if chosen.is_empty(): chosen = str(adult.get("uid",""))
		if adult.get("household_id","?")==child.get("household_id",""):
			chosen = str(adult.get("uid",""))
			break
	child.guardian_uid = chosen
	if chosen.is_empty(): return
	var caretaker: Dictionary = life.operations.profile(chosen)
	var target: String = life.households.home_of(region,int(caretaker.id))
	var current: String = life.households.home_of(region,int(child.id))
	var safe_adult := false
	var current_home: Dictionary = state.data.properties.get(current,{})
	if current_home.get("built",false) and int(current_home.get("damage",0))==0:
		for resident in current_home.residents:
			var profile: Dictionary = life.regions.profile(region,int(resident))
			if not profile.is_empty() and not profile.get("dead",false) and int(profile.get("age",26))>=18: safe_adult = true
	var destination: Dictionary = state.data.properties.get(target,{})
	if not safe_adult and target!=current and destination.get("built",false) and int(destination.get("damage",0))==0 and destination.residents.size()<int(destination.get("capacity",8)):
		life.households.move_residence(child,region,target)
		life.community.remember(child,"guardian_home:"+chosen,"Vasimin güvenli evine yerleştim.",0)
	if int(child.get("life_hunger",0))<15: return
	var stock: Dictionary = caretaker.get("personal_stock",{})
	for item in stock:
		var nutrition: int = int(catalog.entries.get(item,{}).get("nutrition",{}).get("hunger",0))
		if nutrition<=0 or int(stock[item])<=0: continue
		stock[item] -= 1
		child.life_hunger = maxi(0,int(child.life_hunger)-nutrition)
		break

func settle(deceased: Dictionary, region: String) -> void:
	var uid: String = deceased.get("uid",region+":"+str(deceased.id))
	if estates().has(uid): return
	var heirs: Array = []
	if not str(deceased.get("household_id","")).is_empty():
		for other_region in catalog.entries:
			if catalog.entries[other_region].kind!="region": continue
			for person in life.regions.people(other_region):
				if not person.get("dead",false) and not person.has("moved_to") and person.get("household_id","?")==deceased.household_id: heirs.append(person)
	var money := maxi(0,int(deceased.get("money",0)))
	var identifiers: Array = []
	for heir in heirs: identifiers.append(str(heir.get("uid","")))
	estates()[uid] = {"coins":money,"heirs":identifiers,"unclaimed":heirs.is_empty()}
	estates()[uid].stock = deceased.get("personal_stock",{}).duplicate(true) if heirs.is_empty() else {}
	if heirs.is_empty(): deceased.personal_stock = {}
	deceased.money = 0
	if not heirs.is_empty():
		for index in range(heirs.size()):
			heirs[index].money = int(heirs[index].get("money",0))+int(money/heirs.size())+(1 if index<money%heirs.size() else 0)
		if deceased.get("personal_stock") is Dictionary:
			if not heirs[0].has("personal_stock"): heirs[0].personal_stock = {}
			for item in deceased.personal_stock: heirs[0].personal_stock[item] = int(heirs[0].personal_stock.get(item,0))+int(deceased.personal_stock[item])
			deceased.personal_stock = {}
	for property in state.data.properties.values():
		if property.region==region: property.residents.erase(int(deceased.id))
		if not (property.region==region and int(deceased.id) in property.owners) and uid not in property.get("owner_uids",[]): continue
		if property.region==region: property.owners.erase(int(deceased.id))
		if not property.has("owner_uids"): property.owner_uids = []
		property.owner_uids.erase(uid)
		for heir in heirs:
			var local: Dictionary = life.regions.profile(property.region,int(heir.id))
			if local.get("uid","")==heir.get("uid","") and not local.has("moved_to"):
				if int(heir.id) not in property.owners: property.owners.append(int(heir.id))
			elif str(heir.uid) not in property.owner_uids: property.owner_uids.append(str(heir.uid))
		if heirs.is_empty(): property.estate_uid = uid
		property.history.append({"from":[int(deceased.id)],"to":property.owners.duplicate(),"at":state.now(),"reason":"miras"})
		property.erase("storage_members")
		property.erase("resident_storage")
		property.erase("offer")
