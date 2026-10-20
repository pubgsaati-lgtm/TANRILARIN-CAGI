extends "res://scripts/life/LifeService.gd"

func initialize() -> void:
	var data: Dictionary = life.community.data()
	if not data.has("groups"): data.groups = {}
	for region in ["karakuyu","sile"]:
		var people: Array = life.regions.people(region)
		for person in people:
			if person.get("dead",false): continue
			if not person.has("social_priority"): person.social_priority = ["aid","power","tradition"][int(person.id)%3]
			if not person.has("social_links"):
				person.social_links = {}
				for other in people:
					if person.id == other.id or other.get("dead",false): continue
					var family: bool = person.get("household_id","") == other.get("household_id","") and not str(person.get("household_id","")).is_empty()
					person.social_links[str(other.get("uid",""))] = "family" if family else ("friend" if (int(person.id)+int(other.id))%4 == 0 else "acquaintance")

func advance(now: float) -> void:
	initialize()
	var day := int(floorf(now/1440))
	if day <= int(state.data.receipts.get("groups_day",day-1)): return
	state.data.receipts.groups_day = day
	for region in ["karakuyu","sile"]:
		var dissent: Array = []
		for person in life.regions.people(region):
			if person.get("dead",false): continue
			if person.get("follower",false) and int(person.get("loyalty",50))<25 and int(person.get("doubt",0))>70 and not life.operations.reserved(str(person.get("uid",""))): dissent.append(person)
			if person.has("uniform") and person.get("uniform_mode","") == "daily":
				for other in life.regions.people(region):
					if other.get("dead",false) or other.id == person.id: continue
					var caption := "Cübbesinden topluluğunu tanıdım."
					if int(other.get("trust",50))>=60: caption += " Selam verdim."
					elif int(other.get("trust",50))<30: caption += " Mesafemi koruyorum."
					life.community.remember(other,"recognition_"+str(person.get("uid",""))+"_"+str(day),caption,0)
		if dissent.size()>=2:
			var identifier: String = region+".group_"+str(day)
			var members: Array = []
			for person in dissent:
				person.follower = false
				person.social_group = identifier
				members.append(str(person.get("uid","")))
				life.community.remember(person,"split_"+identifier,"Önceliklerimiz uyuşmadı; ayrı bir topluluk kurduk.",-5)
			life.community.data().groups[identifier] = {"region":region,"name":str(dissent[0].name)+" topluluğu","members":members,"priority":dissent[0].social_priority,"created":now}
			game._event(str(dissent[0].name)+" ve arkadaşları topluluktan ayrıldı.")
		for person in life.regions.people(region):
			if person.get("dead",false) or not person.get("follower",false): continue
			for other in life.regions.people(region):
				if other.get("dead",false) or person.social_links.get(str(other.get("uid","")),"") not in ["family","friend"]: continue
				life.community.remember(other,"influence_"+str(person.get("uid",""))+"_"+str(day),"Yakınımın inancını düşündüm.",1 if int(person.get("trust",0))>=60 else -1)

func destination(person: Dictionary) -> Vector2:
	var group := str(person.get("social_group",""))
	if group.is_empty() and not person.get("follower",false): return Vector2.ZERO
	var anchor := Vector2(1285,1075) if group.is_empty() else Vector2(1150,920)
	return anchor+Vector2((int(person.id)%4)*28,(int(person.id)%3)*24)

func mediate(complainant: Dictionary) -> void:
	for person in life.regions.people(state.data.region_id):
		if person.get("dead",false) or not person.get("follower",false): continue
		if person.get("social_priority","aid") == "aid":
			complainant.hostility = maxi(0,int(complainant.get("hostility",0))-10)
			life.community.remember(person,"mediate_"+str(game.day),"Komşumuzla konuşup gerilimi azalttım.",0)
			return
