extends "res://scripts/life/LifeService.gd"
func data() -> Dictionary: return life.continuity.data().scene
func tick() -> void:
	var root: Dictionary=life.continuity.data()
	if not data().is_empty():
		if state.now()>=float(data().until): data().clear()
		return
	if game.inside_home or busy() or state.now()<float(root.last_scene)+1440: return
	for first in game.villagers:
		if not known(first) or not nearby(first) or first.move_mode!="market" or life.operations.reserved(str(first.data.uid)): continue
		for second in game.villagers:
			if second==first or not known(second) or not second.visible or second.move_mode!="market" or second.data.get("dead",false): continue
			if first.position.distance_to(second.position)>80 or maxi(int(first.data.get("hostility",0)),int(second.data.get("hostility",0)))<30: continue
			data().merge({"first":str(first.data.uid),"second":str(second.data.uid),"until":state.now()+60},true)
			root.last_scene=state.now()
			first.say("Sözümü kesmeden dinle; bu tartışmayı sakin konuşalım.",5)
			return
func menu(person) -> void:
	if data().is_empty() or str(person.data.uid) not in [data().first,data().second]: return
	life.quick.button("Pazar tartışması · İki tarafı dinle",func(): life.quick.feedback.text=resolve().reason)
func resolve() -> Dictionary:
	if data().is_empty() or state.now()>=float(data().until): return result(false,"Tartışma sona ermiş.")
	var people: Array=[]
	for uid in [data().first,data().second]:
		var found=null
		for person in game.villagers:
			if str(person.data.uid)==uid: found=person
		if found==null or not nearby(found) or not known(found) or busy(): return result(false,"İki tarafla da yüz yüze konuşmalısın.")
		people.append(found)
	data().clear()
	for person in people:
		person.data.hostility=maxi(0,int(person.data.get("hostility",0))-3)
		life.community.remember(person.data,"market_mediation:"+str(game.day),"Pazarda iki tarafı da dinledi.",1)
	game._advance_time(10)
	return result(true,"İki tarafı dinledin. Gerilim azaldı; alışveriş kararı yine onların.")
