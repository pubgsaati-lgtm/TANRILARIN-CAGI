extends "res://scripts/life/LifeService.gd"

func reserved(profile: Dictionary) -> bool:
	return profile.get("escort_mode","") in ["follow","wait"] and not profile.get("dead",false)

func active() -> bool:
	for person in game.villagers:
		if reserved(person.data) and person.data.escort_mode=="follow": return true
	return false

func willing(profile: Dictionary) -> bool:
	var hour := int(game.minute/60)
	return not profile.get("dead",false) and int(profile.get("age",26))>=18 and profile.get("follower",false) and int(profile.get("loyalty",0))>=int(life.tuning.config.escort.loyalty) and int(profile.get("life_hunger",0))<int(life.tuning.config.escort.hunger_limit) and not profile.get("life_statuses",{}).has("illness") and hour>=6 and hour<21 and not (profile.get("employment","")=="employed" and hour>=8 and hour<17)

func invite(identifier: int) -> Dictionary:
	var person = npc(identifier)
	if not nearby(person) or busy(): return result(false,"Eşlik teklifini yüz yüze konuşmak için kişiye yaklaş.")
	if not known(person): return life.personality.refuse(person,"escort","Seni tanımadan peşine takılamam. Önce tanışalım.")
	if person!=null and life.home_visitors.reserved(person.data): return result(false,"Kapı ziyaretini tamamlamalıyım.")
	if not willing(person.data):
		var reason := "Sana eşlik edecek kadar yakın hissetmiyorum; kendi işlerime devam edeceğim."
		if int(person.data.get("life_hunger",0))>=int(life.tuning.config.escort.hunger_limit) or person.data.get("life_statuses",{}).has("illness"): reason = "Önce yemek yiyip dinlenmem gerekiyor. Şimdi yola çıkamam."
		elif int(game.minute/60)%24<6 or int(game.minute/60)%24>=21: reason = "Gece oldu; evimde dinlenmek istiyorum. Gündüz konuşalım."
		elif person.data.get("employment","")=="employed": reason = "İşim bitmedi. Şimdi seninle gelirsem sorumluluğumu aksatırım."
		return life.personality.refuse(person,"escort",reason)
	if life.operations.reserved(str(person.data.get("uid",""))) or life.gatherings.reserved(identifier) or life.property_links.reserved(person.data): return result(false,"Başka bir sorumluluğum var.")
	var count := 0
	for profile in life.regions.people(state.data.region_id):
		if reserved(profile): count += 1
	if reserved(person.data): return result(false,"Zaten gruptayım.")
	if count>=int(life.tuning.config.escort.maximum): return result(false,"Gönüllü refakat grubu kapasitesi dolu.")
	person.data.escort_mode = "follow"
	person.data.escort_region = state.data.region_id
	person.say("Bir süre sana eşlik edebilirim.",4)
	return result(true,"Gruba katıldı. F6 çağır · F7 bekle · F8 dağıl.")

func release(person) -> void:
	person.data.erase("escort_mode")
	person.data.erase("escort_region")
	if person.data.has("escort_home"):
		person.data.erase("escort_home")
		person.data.erase("gathering_venue")
		person.visible = not person.data.get("dead",false)
	if person.move_mode=="life_escort": person.go_to(person.position,"routine")

func command(mode: String) -> Dictionary:
	if mode not in ["follow","wait","dismiss"] or game.game_over: return result(false,"Grup komutu geçersiz.")
	for person in game.villagers:
		if life.road_party.reserved(str(person.data.get("uid",""))): continue
		if not reserved(person.data): continue
		if mode=="dismiss": release(person)
		else:
			person.data.escort_mode = mode
			if mode=="wait" and person.move_mode=="life_escort": person.go_to(person.position,"life_escort")
	return result(true,{"follow":"Grubu çağırdın.","wait":"Grup bulunduğu yerde bekliyor.","dismiss":"Gönüllüleri serbest bıraktın."}[mode])

func tick() -> void:
	var index := 0
	for person in game.villagers:
		if life.road_party.reserved(str(person.data.get("uid",""))): continue
		if not reserved(person.data): continue
		if not willing(person.data) or person.data.get("escort_region","")!=state.data.region_id or life.operations.reserved(str(person.data.get("uid",""))):
			release(person)
			continue
		if not game.inside_home and person.data.has("escort_home"):
			person.data.erase("escort_home")
			person.data.erase("gathering_venue")
			person.visible = true
		if person.move_mode in ["attack","flee","defend","down","life_escape"] or person.data.escort_mode=="wait": continue
		if game.inside_home:
			var property: Dictionary = state.data.properties.get(life.home_id,{})
			if property.is_empty() or not life.properties.can_enter(life.home_id): continue
			var entrance: Vector2 = point(property)
			if person.position.distance_to(entrance)>40:
				if person.move_mode!="life_escort" or person.destination.distance_to(entrance)>5: person.go_to(entrance,"life_escort")
			elif index<mini(10,int(property.get("capacity",8))):
				person.data.escort_home = life.home_id
				person.data.gathering_venue = life.home_id
				person.visible = false
			index += 1
			continue
		var angle := PI*2*index/10
		var destination: Vector2 = game.player.position+Vector2(cos(angle),sin(angle))*int(life.tuning.config.escort.radius)
		if person.position.distance_to(destination)>24 and (person.move_mode!="life_escort" or person.destination.distance_to(destination)>24): person.go_to(destination,"life_escort")
		index += 1
	if index>=3:
		for witness in game.villagers:
			if reserved(witness.data) or witness.data.get("dead",false) or witness.position.distance_to(game.player.position)>220: continue
			var key := "escort:"+str(game.day)
			var hostile := int(witness.data.get("hostility",0))>=40
			life.community.remember(witness.data,key,"Kalabalık bir grupla dolaşıyorlar.",-1 if hostile else 0)
			if hostile: witness.data.fear = maxi(int(witness.data.get("fear",0)),mini(35,index*3))

func guests(occupied: Array) -> Array:
	var found: Array = []
	var positions: Array = []
	for row in range(2):
		for column in range(8):
			var position := Vector2(350+column*80,550+row*55)
			if not game.v07_home.walkable(position): continue
			var free := true
			for seat in occupied:
				if position.distance_to(Vector2(seat.x,seat.y))<45: free = false
			if free: positions.append(position)
	for person in game.villagers:
		if not reserved(person.data) or person.data.get("escort_home","")!=life.home_id or positions.is_empty(): continue
		var at: Vector2 = positions.pop_front()
		found.append({"id":int(person.data.id),"x":at.x,"y":at.y,"seated":false,"uniform":person.data.get("uniform",{})})
	return found
