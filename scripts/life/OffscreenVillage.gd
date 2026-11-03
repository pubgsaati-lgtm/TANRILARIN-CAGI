extends "res://scripts/life/LifeService.gd"
## Absent villages use the same finite shop stocks and daily receipts as visible NPCs.
func shopping(profile: Dictionary, region: String, day: int) -> bool:
	if profile.get("dead",false) or int(profile.get("age",26))<18 or life.operations.reserved(str(profile.get("uid",""))): return false
	if int(profile.get("daily_purchase",-1))>=day or int(profile.get("personal_stock",{}).get("food.bread",0))>=3: return false
	var before: int = int(profile.get("money",0))
	if life.seasonal.purchase(profile,region,"food.bread",1)!=1: return false
	profile.daily_purchase=day
	life.conversation_care.outcomes().purchase(profile,"food.bread",before-int(profile.money))
	return true
func family_evening(people: Array, day: int) -> void:
	for first in people:
		if first.get("dead",false) or life.operations.reserved(str(first.get("uid",""))): continue
		var household: String = str(first.get("household_id",""))
		var home: String = str(first.get("residence",""))
		if household.is_empty() or home.is_empty(): continue
		for second in people:
			if second.get("dead",false) or second.get("uid")==first.get("uid") or second.get("household_id","")!=household or second.get("residence","")!=home: continue
			if life.operations.reserved(str(second.get("uid",""))): continue
			var uid: String = str(second.get("uid",""))
			if not first.has("bonds"): first.bonds={}
			var previous: Dictionary = first.bonds.get(uid,{})
			if int(previous.get("day",-1))>=day or (previous.is_empty() and first.bonds.size()>=64): continue
			var tension: bool = first.get("follower",false)!=second.get("follower",false) and maxi(int(first.get("hostility",0)),int(second.get("hostility",0)))>=50
			first.bonds[uid]={"affinity":clampi(int(previous.get("affinity",0))+(-2 if tension else 1),-100,100),"day":day,"kind":"partner" if first.get("partner_uid","")==uid else "family"}
func advance(from: float, to: float) -> void:
	if to<=from: return
	for day in range(int(floorf(from/1440)),int(floorf(to/1440))+1):
		for region in ["karakuyu","sile"]:
			if region==state.data.region_id: continue
			var people: Array = life.regions.people(region)
			if day*1440+17*60>from and day*1440+17*60<=to:
				for profile in people: shopping(profile,region,day)
			if day*1440+19*60>from and day*1440+19*60<=to: family_evening(people,day)
