extends "res://scripts/life/LifeService.gd"
func data() -> Dictionary:
	var root: Dictionary = life.community.data()
	if not root.has("conversation_care"): root.conversation_care = {"serial":0,"promises":[]}
	return root.conversation_care
func promises() -> Array: return data().promises
func needed(person, kind: String) -> bool:
	if person==null or person.data.get("dead",false): return false
	var needs: Dictionary = life.requests.describe(int(person.data.id))
	return bool(needs.get("health",false)) if kind=="health" else int(needs.get("food" if kind=="food" else "money",0))>0
func promise(id: int, kind: String, amount: int = 1, hours: int = 24) -> Dictionary:
	var person = npc(id)
	if amount<1 or amount>10000 or hours<1 or hours>168 or (kind=="health" and amount!=1): return result(false,"Miktar 1–10000; süre 1–168 saat olmalı. Bakım sözü tek müdahaledir.")
	if kind not in ["food","health","money"] or id not in life.conversation.audience() or not known(person) or not needed(person,kind): return result(false,"Burada bulunan, tanıdığın ve gerçekten ihtiyacı olan kişiyi seç.")
	for job in promises():
		if job.uid==str(person.data.uid) and job.kind==kind and (job.status=="pending" or int(float(job.created)/1440)==int(state.now()/1440)): return result(false,"Bu ihtiyaca zaten söz verdin.")
	if promises().filter(func(p): return p.status=="pending").size()>=20: return result(false,"Önce verdiğin sözleri tamamla.")
	while promises().size()>=128:
		var old: Array = promises().filter(func(p): return p.status!="pending")
		if old.is_empty(): return result(false,"Söz defteri dolu.")
		promises().erase(old[0])
	data().serial = int(data().serial)+1
	promises().append({"id":str(data().serial),"uid":str(person.data.uid),"npc":id,"region":state.data.region_id,"kind":kind,"created":state.now(),"due":state.now()+hours*60,"status":"pending","amount":amount,"delivered":0})
	life.conversation.record("promise",str(person.data.name)+": %d saat içinde %d %s sözü verildi." % [hours,amount,{"food":"ekmek/öğün","health":"bakım","money":"altın"}[kind]])
	return result(true,"Söz kaydedildi. Belirlediğin sürede söz verdiğin miktarın tamamı gerekiyor; söz vermek güven kazandırmaz.")
func on_help(person, kind: String, amount: int = 0) -> void:
	if person==null: return
	if kind=="coins" and amount>0: outcomes().fund(person.data,amount)
	var memory="İhtiyacım olduğunda bana gerçekten yardım ettin."
	if kind=="coins" and amount>0: memory="Geçen görüşmede bana %d altın verdin. Yardımın ardından geçim için eksik miktarım %d altın." % [amount,int(life.requests.describe(int(person.data.id)).money)]
	elif kind=="food.bread" and amount>0: memory="Bana %d ekmek verdin; o sırada açlığım azaldı." % amount
	life.community.remember(person.data,"direct_help:"+str(game.day)+":"+kind,memory,0)
	var need: String = "food" if kind=="food.bread" else ("money" if kind=="coins" else kind)
	for job in promises():
		if job.status!="pending" or job.uid!=str(person.data.uid) or job.kind!=need: continue
		if state.now()>float(job.due): advance(state.now()); continue
		job.delivered=mini(int(job.get("amount",1)),int(job.get("delivered",0))+maxi(1,amount))
		if int(job.delivered)<int(job.get("amount",1)):
			life.conversation.record("partial",str(person.data.name)+": sözün %d/%d kısmı ulaştı." % [int(job.delivered),int(job.amount)])
			continue
		job.status = "fulfilled"
		life.community.remember(person.data,"care_ok:"+job.id,"Verdiğin yardım sözünü tuttun.",2)
		life.conversation.record("fulfilled",str(person.data.name)+": yardım sözü tutuldu.")
	life.conversation.record("help",str(person.data.name)+": gerçek "+{"food":"yemek","health":"bakım","money":"para"}.get(need,need)+" yardımı aldı.")
func help(id: int, kind: String, amount: int = 5) -> Dictionary:
	var person = npc(id)
	if not nearby(person) or not known(person) or busy(): return result(false,"Gerçek yardım için kişiye yaklaş; sohbeti gizleyip yanına yürüyebilirsin.")
	if amount<1 or amount>10000: return result(false,"Geçerli bir yardım miktarı seç.")
	if not needed(person,kind): return result(false,"Bu yardıma ihtiyacı yok.")
	if kind=="food": return life.requests.aid(id,"food.bread",1)
	if kind=="money": return life.requests.aid(id,"coins",mini(amount,int(life.requests.describe(id).money)))
	if kind=="health":
		for key in life.alchemy.RECIPES:
			if life.requests.has_status(person.data,str(life.alchemy.RECIPES[key].status)) and life.alchemy.knows(key) and life.alchemy.count(key)>0: return life.alchemy.apply(key,id)
		return result(false,"Rahatsızlığa uygun, bildiğin hazırlanmış ilaç gerekiyor. Şifacılık ekranında hazırla.")
	return result(false,"Yardım türü bilinmiyor.")
func advance(now: float) -> void:
	for job in promises():
		if job.status!="pending" or now<=float(job.due): continue
		var profile: Dictionary = life.regions.profile(job.region,int(job.npc))
		job.status = "broken"
		if profile.is_empty() or profile.get("dead",false) or str(profile.get("uid",""))!=job.uid: job.status="closed"; continue
		life.community.remember(profile,"care_fail:"+job.id,"Yardım edeceğini söyledin ama süresi geçti.",-3)
		profile.doubt = clampi(int(profile.get("doubt",0))+2,0,100)
		life.conversation.record("broken",str(profile.get("name","Bir kişi"))+": yardım sözünün süresi geçti.")
func recall(profile: Dictionary) -> String:
	var fulfilled=""
	for index in range(promises().size()-1,-1,-1):
		var job: Dictionary = promises()[index]
		if job.uid!=str(profile.get("uid","")): continue
		if job.status=="pending": return "Söz verdiğin yardımın %d/%d kısmı geldi; kalanını bekliyorum." % [int(job.get("delivered",0)),int(job.get("amount",1))]
		if job.status=="fulfilled" and fulfilled.is_empty(): fulfilled="Geçen sefer sözünü tutup yardım ettin; bunu unutmadım."
		if job.status=="broken": return "Yardım edeceğini söylemiştin ama beklediğim yardım gelmedi."
	var outcome=outcomes().recall(profile)
	if not outcome.is_empty(): return outcome
	if not fulfilled.is_empty(): return fulfilled
	var memories: Array = profile.get("community_memories",[])
	for index in range(memories.size()-1,-1,-1):
		if str(memories[index].get("key","")).begins_with("direct_help:") or str(memories[index].get("key","")).begins_with("lodge_meal:"): return str(memories[index].text)
	return ""

func details(id: int) -> String:
	var person=npc(id)
	if person==null or id not in life.conversation.audience(): return ""
	var needs: Dictionary=life.requests.describe(id)
	var lines: Array[String]=[]
	if disclosed(id,"money") and int(needs.get("money",0))>0: lines.append("Geçim için eksik miktar: %d altın. Verebileceğin: %d altın." % [int(needs.money),mini(int(needs.money),int(game.coins))])
	if disclosed(id,"food") and int(needs.get("food",0))>0: lines.append("Açlık: %d/100. Bir ekmek açlığı 15 azaltır." % int(needs.food))
	if disclosed(id,"health") and needs.get("health",false): lines.append("Bakım ihtiyacı sürüyor; uygun ilaç ve yakından müdahale gerekiyor.")
	return "\n".join(lines)
func continue_need(id: int) -> bool:
	for kind in ["food","money","health"]:
		if needed(npc(id),kind): return true
	return false

func outcomes():
	var service=preload("res://scripts/life/CareOutcomes.gd").new()
	service.setup(life)
	return service
func disclosed(id: int, kind: String) -> bool:
	return outcomes().disclosed(npc(id),kind)
func disclose(id: int, kind: String) -> Dictionary:
	if id not in life.conversation.audience() or not needed(npc(id),kind): return result(false,"Kişi burada değil veya bu ihtiyacı yok.")
	var person=npc(id)
	if int(person.data.get("trust",0))<45 and life.lodge.private_id!=id:
		if life.lodge.is_lodge() and not life.lodge.private_offers.has(id):
			life.lodge.private_offers.append(id)
			life.lodge.private_wait_seconds=180
		return result(false,"Bunu kalabalıkta anlatmak istemiyorum. Dergâh sekmesinden özel görüşmeye geçebiliriz.")
	outcomes().disclose(person,kind)
	return result(true,details(id))
