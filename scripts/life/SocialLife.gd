extends "res://scripts/life/LifeService.gd"

func affinity(first: Dictionary, second: Dictionary) -> int:
	return int(first.get("bonds",{}).get(str(second.get("uid","")),{}).get("affinity",0))

func encounter(first, second, day: int) -> bool:
	if first==second or not first.visible or not second.visible or first.position.distance_to(second.position)>90: return false
	for person in [first,second]:
		if person.data.get("dead",false) or person.move_mode not in ["market","morning"]: return false
	life.visit_reputation.share(first,second)
	life.visit_reputation.share(second,first)
	life.lodge.habits.share(first,second)
	life.lodge.habits.share(second,first)
	var uid: String = second.data.get("uid","")
	var old: Dictionary = first.data.get("bonds",{}).get(uid,{})
	if int(old.get("day",-1))>=day: return false
	var mismatch: bool = first.data.get("follower",false)!=second.data.get("follower",false) and maxi(int(first.data.get("hostility",0)),int(second.data.get("hostility",0)))>=50
	var score := clampi(affinity(first.data,second.data)+(-2 if mismatch else 1),-100,100)
	for pair in [[first,second],[second,first]]:
		var profile: Dictionary = pair[0].data
		var other: Dictionary = pair[1].data
		if not profile.has("bonds"): profile.bonds = {}
		var relationship := "enemy" if score<=-20 else ("friend" if score>=20 else "neighbor")
		if not str(profile.get("household_id","")).is_empty() and profile.get("household_id")==other.get("household_id"): relationship = "family"
		if profile.get("partner_uid","")==other.get("uid","?"): relationship = "partner"
		profile.bonds[str(other.uid)] = {"affinity":score,"day":day,"kind":relationship}
		if not profile.has("social_links"): profile.social_links = {}
		profile.social_links[str(other.uid)] = "family" if relationship=="partner" else ("acquaintance" if relationship=="neighbor" else relationship)
	return true

func tick() -> void:
	for index in range(game.villagers.size()):
		for other in range(index+1,game.villagers.size()):
			encounter(game.villagers[index],game.villagers[other],int(state.now()/1440))

func witness_healing(target) -> void:
	if game.inside_home: return
	for person in game.villagers:
		if person==target or not person.visible or person.data.get("dead",false) or person.data.get("inside",false) or person.position.distance_to(target.position)>140: continue
		life.community.remember(person.data,"witness_heal:"+str(target.data.uid)+":"+str(int(state.now()/1440)),"Bir iyileştirmeye kendi gözlerimle tanık oldum.",2)
		person.say("İyileştiğini gördüm.",3)
	life.community.spread("Bir iyileşme olduğu söyleniyor; söylenti tek başına kanıt değildir.")
