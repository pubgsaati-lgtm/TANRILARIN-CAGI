extends "res://scripts/life/LifeService.gd"
## Loans move the existing physical copy. No book is minted by a conversation.
func loans_for(uid: String) -> Array:
	var found: Array=[]
	for key in life.library.data().copies:
		if life.library.data().copies[key].get("loan",{}).get("uid","")==uid: found.append(key)
	return found
func offer(id: int) -> Dictionary:
	var person=npc(id)
	var chat=life.conversation
	if not life.lodge.is_lodge() or not chat.data().active or chat.data().topic!="own" or int(chat.data().serial)<=0 or id not in chat.audience() or busy(): return result(false,"Kitabını bu sohbette tanıt ve buradaki bir dinleyiciyi seç.")
	if person==null or int(person.data.get("interest",0))<50 or int(person.data.get("trust",0))<40: return result(false,"Ziyaretçi henüz kitabı ödünç almak istemiyor.")
	if not loans_for(str(person.data.uid)).is_empty(): return result(false,"Önce önceki nüshayı iade etmeli.")
	if not life.lodge.room().job.is_empty() and int(life.lodge.room().job.npc)==id: return result(false,"Görevli önce işini bitirsin.")
	var property: Dictionary=state.data.properties.get(life.home_id,{})
	if -1 not in property.get("owners",[]) and not life.career.rewards.has_key(life.home_id): return result(false,"Bu kitaplıktan ödünç verme yetkin yok.")
	for copy in life.library.data().copies.values():
		if copy.room!=life.home_id or copy.has("loan") or str(copy.book)!=str(chat.data().book) or copy.get("stolen",false) or copy.get("borrowed",false): continue
		var target=shelf_target(str(copy.shelf))
		if target.is_empty(): continue
		var at: Vector2=game.v07_home.guest_positions.get(str(id),game.v07_home.ENTRY)
		if at.distance_to(Vector2(target.x,target.y))>12 and game.v07_home.guest_route(at,Vector2(target.x,target.y)).is_empty(): continue
		copy.loan={"uid":str(person.data.uid),"npc":id,"venue":life.home_id,"shelf":str(copy.shelf),"phase":"pickup","due":state.now()+1440.0,"seconds":0.0}
		chat.add_line(str(person.data.name) if known(person) else "Bir ziyaretçi","Kitabını okuyup düşünmek istiyorum. Raftaki nüshayı alıp sonraki ziyaretimde iade edeceğim.")
		return result(true,"Ziyaretçi kitabı almak için kitaplığa gidiyor.")
	return result(false,"Bu kitabın rafta izinli, boşta bir basılı nüshası gerekiyor.")
func shelf_target(shelf: String) -> Dictionary:
	for item in game.v07_home.furniture:
		if int(item.get("type",-1))!=6 or life.library.shelf_id(item)!=shelf: continue
		var at: Vector2=game.v07_home.seats.free_origin(Vector2(item.x,item.y)+Vector2(0,65))
		if game.v07_home.walkable(at): return {"x":at.x,"y":at.y}
	return {}
func adjust(found: Array) -> Array:
	for copy in life.library.data().copies.values():
		var loan: Dictionary=copy.get("loan",{})
		if loan.is_empty() or loan.venue!=life.home_id: continue
		if loan.phase=="held" and state.now()<float(loan.due): continue
		var target=shelf_target(str(loan.shelf))
		if target.is_empty(): continue
		for guest in found:
			if int(guest.id)!=int(loan.npc) or guest.get("leaving_worship",false): continue
			var person=npc(int(loan.npc))
			if person==null or str(person.data.uid)!=str(loan.uid): continue
			if loan.phase=="held": loan.phase="return"; loan.seconds=0.0
			guest.merge({"x":target.x,"y":target.y,"can_sit":false,"seated":false,"studio_action":"","studio_facing":3},true)
			var at: Vector2=game.v07_home.guest_positions.get(str(loan.npc),game.v07_home.ENTRY)
			if at.distance_to(Vector2(target.x,target.y))<=12: guest.studio_action="pickup"
	return found
func tick(delta: float) -> void:
	if not game.inside_home: return
	for copy in life.library.data().copies.values():
		var loan: Dictionary=copy.get("loan",{})
		if loan.is_empty() or loan.venue!=life.home_id or loan.phase=="held": continue
		var person=npc(int(loan.npc))
		if person==null or person.data.get("dead",false) or str(person.data.uid)!=str(loan.uid):
			if loan.phase=="pickup": copy.erase("loan")
			continue
		if int(loan.npc) not in life.conversation.audience():
			if loan.phase=="pickup": copy.erase("loan")
			continue
		var target=shelf_target(str(loan.shelf))
		if target.is_empty(): continue
		var at: Vector2=game.v07_home.guest_positions.get(str(loan.npc),game.v07_home.ENTRY)
		if at.distance_to(Vector2(target.x,target.y))>12: loan.seconds=0.0; continue
		loan.seconds=float(loan.seconds)+delta
		if float(loan.seconds)<2: continue
		if loan.phase=="pickup":
			if copy.room!=loan.venue or copy.shelf!=loan.shelf: copy.erase("loan"); continue
			copy.room="npc:"+str(loan.uid)
			copy.shelf=""
			loan.phase="held"
			loan.due=state.now()+1440.0
			loan.seconds=0.0
			life.conversation.record("book",str(person.data.name)+" raf nüshasını ödünç aldı: "+str(copy.title))
		elif copy.room=="npc:"+str(loan.uid) and life.library.shelf_count(str(loan.venue),str(loan.shelf))<50:
			copy.room=loan.venue
			copy.shelf=loan.shelf
			copy.erase("loan")
			life.conversation.add_line(str(person.data.name),"Kitabını okudum; aldığım nüshayı rafına geri koydum.")
			life.conversation.record("book","Ödünç kitap kendi rafına iade edildi.")
