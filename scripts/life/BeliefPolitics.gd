extends "res://scripts/life/LifeService.gd"
const SCHEMA = preload("res://scripts/life/BeliefPoliticsSchema.gd")
const LABELS := {"aid":"Dayanışma","power":"Otorite","tradition":"Gelenek"}
func data() -> Dictionary:
	var root: Dictionary=life.powers.data()
	if not root.has("politics"): root.politics=SCHEMA.defaults()
	return root.politics
func chronicle(key: String, title: String, detail: String) -> void:
	if life.get("history")!=null: life.history.record(key,title,detail,"belief")
func profile(uid: String, region: String) -> Dictionary:
	for person in life.regions.people(region):
		if str(person.get("uid",""))==uid and not person.get("dead",false): return person
	return {}
func sync_groups() -> void:
	var groups:Dictionary=life.community.data().get("groups",{})
	for key in groups:
		var group:Dictionary=groups[key]
		if not data().groups.has(key):
			if data().groups.size()>=512: continue
			data().groups[key]={"leader":"","treasury":0,"priority":group.get("priority","aid"),"stance":"rival","relation":20,"meeting_day":-1}
		var ledger:Dictionary=data().groups[key]
		var members:Array=[]
		for uid in group.members:
			var person:Dictionary=profile(str(uid),str(group.region))
			if not person.is_empty() and str(person.get("social_group",""))==str(key): members.append(uid)
		if ledger.leader not in members: ledger.leader=str(members[0]) if not members.is_empty() else ""
func advance(now: float) -> void:
	if not is_finite(now) or now<0: return
	sync_groups()
	var day:=int(now/1440)
	if day<=int(data().last_day): return
	# One settled day per call, never a catch-up loop that drains absent villagers.
	data().last_day=day
	for key in data().groups:
		var group:Dictionary=life.community.data().groups.get(key,{})
		if group.is_empty(): continue
		var ledger:Dictionary=data().groups[key]
		var donated:Dictionary={}
		for uid in group.members:
			if donated.has(str(uid)): continue
			donated[str(uid)]=true
			var person:Dictionary=profile(str(uid),str(group.region))
			if person.is_empty() or str(person.get("social_group",""))!=str(key) or life.operations.reserved(str(uid)): continue
			if int(person.get("money",0))>10 and int(ledger.treasury)<1000000:
				person.money=int(person.money)-1
				ledger.treasury+=1
		# Aid groups return pooled money to their poorest member; no currency creation.
		if ledger.priority=="aid" and int(ledger.treasury)>0:
			for uid in group.members:
				var person:Dictionary=profile(str(uid),str(group.region))
				if not person.is_empty() and str(person.get("social_group",""))==str(key) and int(person.get("money",0))<5 and not life.operations.reserved(str(uid)):
					person.money=int(person.get("money",0))+1
					ledger.treasury-=1
					break
	var membership:=str(data().membership)
	if data().groups.has(membership) and life.community.data().groups.get(membership,{}).get("region","")==state.data.region_id:
		var member_group:Dictionary=data().groups[membership]
		if member_group.priority=="aid" and member_group.stance=="friendly" and int(member_group.treasury)>0 and game.coins<5:
			member_group.treasury-=1
			game.coins+=1
func after_sermon(attendees: Array) -> void:
	for person in attendees:
		if person==null or person.data.get("dead",false) or person not in game.villagers or life.journey.data().active: continue
		var uid:=str(person.data.uid)
		var old:Dictionary=data().interpretations.get(uid,{})
		if int(old.get("sermon",-1))>=int(game.sermon_count): continue
		if not data().interpretations.has(uid) and data().interpretations.size()>=512: continue
		var priority:=str(person.data.get("social_priority","aid"))
		var compatible:bool=(priority=="aid" and "paylasim" in game.society.doctrine) or (priority=="power" and "disiplin" in game.society.doctrine) or (priority=="tradition" and "gizem" in game.society.doctrine)
		var wording:String={"aid":"İnanç, ihtiyacı olan herkesle paylaşmaktır.","power":"İnanç, liderin sözüne düzen içinde uymaktır.","tradition":"İnanç, törenleri ve eski usulleri korumaktır."}[priority]
		if not compatible: wording+=" Öğretide kendi önceliğime yeterince yer bulamadım."
		data().interpretations[uid]={"priority":priority,"text":wording,"sermon":int(game.sermon_count),"corrected":false,"heard":false}
		person.data.doubt=clampi(int(person.data.get("doubt",0))+(0 if compatible else 2),0,100)
		life.community.remember(person.data,"interpretation:"+str(game.sermon_count),wording,0)
func explain(identifier: int, correct: bool=false) -> Dictionary:
	var person=npc(identifier)
	if busy() or not nearby(person) or not known(person) or life.journey.data().active: return result(false,"Tanıdığın kişiyle yüz yüze konuşmalısın.")
	if life.operations.reserved(str(person.data.uid)): return result(false,"Önce kişinin görevden dönmesini bekle.")
	var entry:Dictionary=data().interpretations.get(str(person.data.uid),{})
	if entry.is_empty(): return result(false,"Önce bir vaazını dinlemeli.")
	if not correct:
		entry.heard=true
		return result(true,str(entry.text))
	if not entry.heard or entry.corrected: return result(false,"Önce yorumunu dinle; bu vaazı yalnız bir kez açıklayabilirsin.")
	entry.corrected=true
	chronicle("interpretation:"+str(person.data.uid)+":"+str(entry.sermon),"İnanç üzerine açıklama",str(person.data.name)+" kendi önceliğini koruyarak niyetini dinledi.")
	person.data.doubt=maxi(0,int(person.data.get("doubt",0))-1)
	return result(true,"Kendi önceliğini koruyor; niyetini daha iyi anladı. Kuşkusu bir puan azaldı.")
func leader(key: String):
	if not life.community.data().groups.has(key) or not data().groups.has(key): return null
	var group:Dictionary=life.community.data().groups[key]
	if group.region!=state.data.region_id: return null
	for person in game.villagers:
		if str(person.data.uid)==str(data().groups[key].leader) and str(person.data.get("social_group",""))==key: return person
	return null
func negotiate(key: String, action: String) -> Dictionary:
	var person=leader(key)
	if person==null or busy() or not nearby(person) or not known(person) or life.journey.data().active: return result(false,"Topluluğun yaşayan lideriyle yüz yüze görüşmelisin.")
	if life.operations.reserved(str(person.data.uid)): return result(false,"Liderin görevden dönmesini bekle.")
	var ledger:Dictionary=data().groups[key]
	var day:=int(state.now()/1440)
	match action:
		"donate":
			if game.coins<5 or int(ledger.treasury)>999995: return result(false,"Bağış için 5 altın ve sandıkta yer gerekiyor.")
			game.coins-=5
			ledger.treasury+=5
			return result(true,"5 altın topluluğun sandığına aktarıldı; bağış sadakat satın almaz.")
		"meeting":
			if int(ledger.meeting_day)>=day or game.coins<3 or int(person.data.get("trust",0))<25: return result(false,"Günde bir görüşme; 3 altın ve en az 25 güven gerekiyor.")
			if int(person.data.get("money",0))>999997: return result(false,"Liderin para kesesi dolu.")
			ledger.meeting_day=day
			game.coins-=3
			person.data.money=int(person.data.get("money",0))+3
			ledger.relation=mini(100,int(ledger.relation)+15)
			if ledger.relation>=50 and ledger.stance=="rival": ledger.stance="neutral"
			return result(true,"Ortak sohbette anlaşmazlıklar konuşuldu; ilişki 15 arttı.")
		"reconcile":
			if int(ledger.relation)<50 or ledger.stance=="friendly": return result(false,"Uzlaşma için önce ortak sohbetlerle en az 50 ilişki kur.")
			ledger.stance="friendly"
			chronicle("peace:"+key,"Topluluklar uzlaştı",str(life.community.data().groups[key].name)+" ile barış sağlandı.")
			return result(true,"Karşılıklı barış sağlandı; topluluk bağımsızlığını koruyor.")
		"join":
			if ledger.stance!="friendly" or not str(data().membership).is_empty(): return result(false,"Katılmak için uzlaşmış olmalı ve başka bağımsız topluluğa bağlı olmamalısın.")
			data().membership=key
			chronicle("joined:"+key+":"+str(day),"Yeni aidiyet",str(life.community.data().groups[key].name)+" topluluğuna dost üye olarak katıldın.")
			return result(true,"Topluluğa dost üye olarak katıldın; sandık liderin denetiminde kalıyor.")
		"leave":
			if data().membership!=key: return result(false,"Bu topluluğa üye değilsin.")
			data().membership=""
			ledger.relation=maxi(0,int(ledger.relation)-10)
			return result(true,"Topluluktan ayrıldın; ilişki 10 azaldı.")
	return result(false,"Geçersiz görüşme.")
