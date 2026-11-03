extends "res://scripts/life/LifeService.gd"
func offer(person) -> Dictionary:
	if not known(person) or not nearby(person) or busy() or not str(person.data.get("community_role","")).is_empty(): return {}
	var uid: String=person.data.uid
	var offers: Dictionary=life.continuity.data().offers
	if offers.has(uid):
		var old: Dictionary=offers[uid]
		if old.until>state.now(): return old if not old.closed else {}
	for role in ["cook","host","messenger"]:
		if life.community.has_role(role,state.data.region_id) or not life.duty_consent.evaluate(person.data,role).ok: continue
		if offers.size()>=128: offers.erase(offers.keys()[0])
		offers[uid]={"role":role,"until":state.now()+2880,"closed":false}
		return offers[uid]
	return {}
func respond(person, accepted: bool) -> Dictionary:
	var proposal:=offer(person)
	if proposal.is_empty(): return result(false,"Şu anda gönüllü bir teklif yok.")
	var outcome: Dictionary=life.community.assign(int(person.data.id),proposal.role) if accepted else result(true,"Teklifi nazikçe geri çevirdin.")
	if outcome.ok: proposal.closed=true
	return outcome
func menu(person) -> void:
	var proposal:=offer(person)
	if proposal.is_empty(): return
	var label: String={"cook":"Yemek hazırlığına yardım etmek isterim.","host":"Toplantı düzeniyle ben ilgilenebilirim.","messenger":"Duyuruları komşulara ben götürebilirim."}[proposal.role]
	life.quick.button(label,func():
		life.quick.clear(str(person.data.name)+" · Gönüllü teklif")
		life.quick.feedback.text=label
		life.quick.button("Kabul et",func(): life.quick.feedback.text=respond(person,true).reason)
		life.quick.button("Şimdilik gerek yok",func(): life.quick.feedback.text=respond(person,false).reason))
