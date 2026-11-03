extends "res://scripts/life/LifeService.gd"
const LABELS={"meal":"Sofrası açık","listened":"Soruları dinliyor","dismissed":"Soruları geçiştiriyor"}
func data() -> Dictionary: return life.continuity.data().reputation
func record(profile: Dictionary, kind: String) -> void:
	var uid: String=profile.get("uid","")
	if uid.is_empty() or not LABELS.has(kind): return
	if not data().has(uid):
		if data().size()>=256: data().erase(data().keys()[0])
		data()[uid]={"meal":0,"listened":0,"dismissed":0,"days":{}}
	var entry: Dictionary=data()[uid]
	var day:=int(state.now()/1440)
	if int(entry.days.get(kind,-1))>=day: return
	entry.days[kind]=day
	entry[kind]=mini(100,int(entry[kind])+1)
func share(first, second) -> void:
	var entry: Dictionary=data().get(str(first.data.uid),{})
	if entry.is_empty(): return
	for kind in LABELS:
		if int(entry.get(kind,0))<1: continue
		life.community.remember(second.data,"visit_report:"+str(first.data.uid)+":"+kind,str(first.data.name)+" kendi ziyaretini anlattı: "+LABELS[kind]+".",0)
func summary() -> String:
	var totals={"meal":0,"listened":0,"dismissed":0}
	for entry in data().values():
		for kind in LABELS:
			if int(entry[kind])>0: totals[kind]+=1
	return "Ziyaret deneyimleri: sofra %d · dinlenen %d · geçiştirilen %d kişi. Söylentiler karşılaşan köylüler arasında yayılır." % [totals.meal,totals.listened,totals.dismissed]
