extends "res://scripts/life/LifeService.gd"
func data() -> Dictionary:
	var root=life.conversation_care.data()
	if not root.has("people"): root.people={}
	return root.people
func record_for(profile: Dictionary) -> Dictionary:
	var uid=str(profile.uid)
	if not data().has(uid):
		while data().size()>=256: data().erase(data().keys()[0])
		data()[uid]={"funds":0,"revealed":[],"outcome":"","at":0.0}
	return data()[uid]
func fund(profile: Dictionary, amount: int) -> void:
	var record=record_for(profile)
	record.funds=mini(100000,int(record.funds)+amount)
func purchase(profile: Dictionary, item: String, price: int) -> void:
	var record=record_for(profile)
	var contribution=mini(int(record.funds),maxi(0,price))
	if contribution<=0: return
	record.funds-=contribution
	var title=str(catalog.entries.get(item,{}).get("name",item))
	record.outcome="Desteğinin %d altınlık kısmını %s almak için kullandım; alışverişi yaptım." % [contribution,title]
	record.at=state.now()
	life.community.remember(profile,"care_spent:"+str(state.now()),record.outcome,0)
func recall(profile: Dictionary) -> String:
	return str(data().get(str(profile.uid),{}).get("outcome",""))
func disclosed(person, kind: String) -> bool:
	return person!=null and kind in data().get(str(person.data.uid),{}).get("revealed",[])
func disclose(person, kind: String) -> void:
	var record=record_for(person.data)
	if kind not in record.revealed: record.revealed.append(kind)
