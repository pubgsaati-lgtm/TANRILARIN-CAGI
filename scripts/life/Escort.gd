extends "res://scripts/life/LifeService.gd"

func reserved(profile: Dictionary) -> bool:
	return profile.get("escort_mode","") in ["follow","wait"] and not profile.get("dead",false)

func willing(profile: Dictionary) -> bool:
	var hour := int(game.minute/60)
	return not profile.get("dead",false) and int(profile.get("age",26))>=18 and profile.get("follower",false) and int(profile.get("loyalty",0))>=int(life.tuning.config.escort.loyalty) and int(profile.get("life_hunger",0))<int(life.tuning.config.escort.hunger_limit) and not profile.get("life_statuses",{}).has("illness") and hour>=6 and hour<21 and not (profile.get("employment","")=="employed" and hour>=8 and hour<17)

func invite(identifier: int) -> Dictionary:
	var person = npc(identifier)
	if not nearby(person) or busy() or not willing(person.data): return result(false,"Şu an sana eşlik etmek istemiyorum; işim, sağlığım veya dinlenmem gerekiyor.")
	if life.operations.reserved(str(person.data.get("uid",""))) or life.gatherings.reserved(identifier): return result(false,"Başka bir sorumluluğum var.")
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
	if person.move_mode=="life_escort": person.go_to(person.position,"routine")

func command(mode: String) -> Dictionary:
	if mode not in ["follow","wait","dismiss"] or game.game_over: return result(false,"Grup komutu geçersiz.")
	for person in game.villagers:
		if not reserved(person.data): continue
		if mode=="dismiss": release(person)
		else:
			person.data.escort_mode = mode
			if mode=="wait" and person.move_mode=="life_escort": person.go_to(person.position,"life_escort")
	return result(true,{"follow":"Grubu çağırdın.","wait":"Grup bulunduğu yerde bekliyor.","dismiss":"Gönüllüleri serbest bıraktın."}[mode])

func tick() -> void:
	var index := 0
	for person in game.villagers:
		if not reserved(person.data): continue
		if not willing(person.data) or person.data.get("escort_region","")!=state.data.region_id or life.operations.reserved(str(person.data.get("uid",""))):
			release(person)
			continue
		if game.inside_home or person.move_mode in ["attack","flee","defend","down","life_escape"] or person.data.escort_mode=="wait": continue
		var angle := PI*2*index/10
		var destination: Vector2 = game.player.position+Vector2(cos(angle),sin(angle))*int(life.tuning.config.escort.radius)
		if person.position.distance_to(destination)>24 and (person.move_mode!="life_escort" or person.destination.distance_to(destination)>24): person.go_to(destination,"life_escort")
		index += 1
