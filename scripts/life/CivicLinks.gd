extends "res://scripts/life/LifeService.gd"

func officials() -> Dictionary:
	var root: Dictionary = life.powers.data()
	if not root.has("officials"): root.officials = {}
	return root.officials

func initialize() -> void:
	for region in ["karakuyu","sile"]:
		var districts: Array = ["central","outer"] if life.districts.expanded(region) else ["central"]
		for district in districts:
			var key: String = region+":"+district
			var incumbent: Dictionary = life.operations.profile(str(officials().get(key,"")))
			if not incumbent.is_empty() and not incumbent.get("dead",false) and int(incumbent.get("age",26))>=18 and not incumbent.has("moved_to") and life.regions.profile(region,int(incumbent.id)).get("uid","")==incumbent.get("uid",""): continue
			officials().erase(key)
			for person in life.regions.people(region):
				if person.get("dead",false) or person.has("moved_to") or int(person.get("age",26))<18 or str(person.get("uid","")) in officials().values(): continue
				officials()[key] = str(person.uid)
				break

func workplace(region: String, district: String) -> Vector2:
	return Vector2(2730,580) if district=="outer" else life.zones.center(region,"meeting")+Vector2(-180,-120)

func route(person) -> bool:
	var uid: String = person.data.get("uid","")
	var key := ""
	for identifier in officials():
		if officials()[identifier]==uid and str(identifier).begins_with(str(state.data.region_id)+":"): key = identifier
	if key.is_empty() or person in game.audience or game.omens.reserved(person) or person.move_mode in ["life_call","life_escape","construction"]: return false
	var hour := int(game.minute/60)
	if hour<9 or hour>=17: return false
	if person.data.get("follower",false) and person.data.get("task","") in ["Odun topla","Taş topla"]: return false
	var destination: Vector2 = workplace(state.data.region_id,key.get_slice(":",1))
	if person.move_mode!="work" or person.destination.distance_to(destination)>5: person.go_to(destination,"work")
	return true

func passive_funerals(now: float) -> void:
	for death in life.powers.data().deaths.values():
		if death.region==state.data.region_id or str(death.household).is_empty(): continue
		var start := float(death.burial_at)-int(death.get("ceremony_window",60))
		var end := float(death.burial_at)+int(death.get("ceremony_window",60))
		if now<start: continue
		for person in life.regions.people(death.region):
			if person.get("dead",false) or person.get("household_id","")!=death.household or int(person.get("age",26))<15 or int(person.get("life_hunger",0))>=80 or life.operations.reserved(str(person.get("uid",""))): continue
			var travel: float = Vector2(person.get("home_x",0),person.get("home_y",0)).distance_to(life.burials.position_for(death))/60
			if start+travel>end or now<start+travel: continue
			if not death.has("funeral_attendees"): death.funeral_attendees = []
			if str(person.uid) in death.funeral_attendees: continue
			death.funeral_attendees.append(str(person.uid))
			life.community.remember(person,"funeral:"+str(death.uid),death.name+" için köyümüzdeki cenazeye katıldım.",0)
