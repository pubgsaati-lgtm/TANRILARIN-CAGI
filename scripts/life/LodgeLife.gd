extends "res://scripts/life/LifeService.gd"
## Room-local hospitality. Costs use the existing bag/depot transaction.
const MEALS = {
	"bread":{"name":"Ekmek","cost":{"food.bread":1},"hunger":15,"thirst":0},
	"water":{"name":"Su","cost":{"food.water":1},"hunger":0,"thirst":25},
	"tea":{"name":"Bitki çayı","cost":{"food.water":1,"core.herb":1},"hunger":0,"thirst":30},
	"soup":{"name":"Çorba","cost":{"food.water":1,"food.raw_meat":1},"hunger":35,"thirst":15}}
var habits=preload("res://scripts/life/LodgeHabits.gd").new()
var books=preload("res://scripts/life/LodgeBooks.gd").new()
func setup(system) -> void:
	super.setup(system)
	books.setup(system)
	habits.setup(system)
var private_offers: Array = []
var private_wait_seconds=0.0
var private_id: int:
	get: return int(private_data().id)
	set(value): private_data().id=value
var private_venue: String:
	get: return str(private_data().venue)
	set(value): private_data().venue=value
var private_position: Vector2:
	get: return Vector2(float(private_data().x),float(private_data().y))
	set(value): private_data().x=value.x; private_data().y=value.y
func private_data() -> Dictionary:
	var root: Dictionary=life.community.data()
	if not root.has("lodge_private"): root.lodge_private={"id":-1,"uid":"","venue":"","x":0.0,"y":0.0}
	return root.lodge_private
func is_lodge() -> bool:
	return game.inside_home and state.data.properties.get(life.home_id,{}).get("building_kind","") in ["dergah","lodge"]
func time_scale() -> float:
	return 0.05 if is_lodge() else 1.0
func room() -> Dictionary:
	var root: Dictionary = life.community.data()
	if not root.has("lodge_rooms"): root.lodge_rooms={}
	if not root.lodge_rooms.has(life.home_id): root.lodge_rooms[life.home_id]={"dirt":0.0,"fuel":0,"job":{},"served":{},"last_visit":-1.0}
	if not root.lodge_rooms[life.home_id].has("cups"): root.lodge_rooms[life.home_id].cups={}
	return root.lodge_rooms[life.home_id]
func audience() -> Array:
	return life.conversation.audience()
func private_candidates() -> Array:
	var found: Array=[]
	for id in audience():
		var person = npc(id)
		if person==null or int(person.data.get("trust",0))<45: continue
		var needs: Dictionary = life.requests.describe(id)
		if needs.get("health",false) or int(needs.get("food",0))>=50 or int(needs.get("money",0))>0: found.append(id)
	return found
func offer_private() -> void:
	private_offers=private_candidates().slice(0,3) if is_lodge() else []
	private_wait_seconds=180.0 if not private_offers.is_empty() else 0.0
	for id in private_offers:
		var person = npc(id)
		life.conversation.add_line(str(person.data.name) if known(person) else "Bir ziyaretçi","Dağılmadan önce bir ihtiyacımı özel olarak konuşabilir miyiz?")
func dismiss_others() -> void:
	for id in audience():
		if id not in private_offers: life.conversation.leave(id,"Sohbet için teşekkür ederim; müsaadenle.")
func accept_private(id: int) -> Dictionary:
	if id not in private_offers or id not in audience(): return result(false,"Ziyaretçi artık burada değil.")
	var person = npc(id)
	var needs: Dictionary = life.requests.describe(id)
	var topic: String = "health" if needs.get("health",false) else ("food" if int(needs.get("food",0))>=50 else "money")
	if not life.conversation_care.needed(person,topic): return result(false,"İhtiyaç artık geçerli değil.")
	var previous_turn: Dictionary=life.conversation.data().pending.duplicate(true)
	private_position=game.v07_home.guest_positions.get(str(id),game.v07_home.ENTRY)
	private_venue=life.home_id
	life.conversation.end()
	life.conversation.data().departures.erase(str(id))
	private_id=id
	private_data().uid=str(person.data.uid)
	life.community.data().settings={"mode":"normal","volume":50}
	private_offers=[]
	person.data.gathering_venue=private_venue
	person.visible=false
	life.conversation.start()
	life.conversation.set_topic("aid" if topic=="money" else topic)
	life.conversation.data().serial=1
	life.conversation.data().present=[id]
	life.conversation.data().arrived[str(id)]=state.now()
	game.v07_home.guest_frame=guests()
	game.v07_home.guest_positions[str(id)]=private_position
	life.conversation.add_line("Sohbet","Özel görüşme başladı. Yalnız bu ziyaretçiye söz verilir.")
	if int(previous_turn.get("npc",-1))==id:
		life.conversation.data().pending=previous_turn
	else: life.conversation.give_floor(id,true)
	return result(true,"Özel görüşme · yardım için ziyaretçiye yaklaş.")
func guests() -> Array:
	if private_id<0 or not game.inside_home or private_venue!=life.home_id: return []
	return [{"id":private_id,"x":private_position.x,"y":private_position.y,"can_sit":false,"seated":false}]
func close_private() -> void:
	if private_id>=0:
		var person = npc(private_id)
		if person!=null and str(person.data.uid)==str(private_data().get("uid","")):
			person.data.erase("gathering_venue")
			person.visible=true
	private_id=-1
	private_offers=[]
func serve(kind: String) -> Dictionary:
	if not is_lodge() or not MEALS.has(kind) or busy(): return result(false,"Dergâhta geçerli bir ikram seç.")
	if kind in ["tea","soup"] and int(room().fuel)<=0: return result(false,"Sıcak ikram için önce şömineye odun taşıt.")
	var meal: Dictionary = MEALS[kind]
	var recipients: Array=[]
	for id in audience():
		var person = npc(id)
		var key := str(game.day)+":"+str(person.data.uid)+":"+kind
		if room().served.has(key) and state.now()-float(room().served[key])<120: continue
		if habits.accepts(person.data,kind): recipients.append(id)
	if recipients.is_empty(): return result(false,"Şu an bu ikrama ihtiyacı olan veya yeniden acıkan dinleyici yok.")
	var costs: Dictionary = meal.cost.duplicate()
	for item in costs: costs[item]=int(costs[item])*recipients.size()
	var paid: Dictionary = life.storage.consume(costs,life.home_id)
	if not paid.ok: return paid
	if kind in ["tea","soup"]: room().fuel-=1
	for id in recipients:
		var person = npc(id)
		person.data.life_hunger=maxi(0,int(person.data.get("life_hunger",0))-int(meal.hunger))
		person.data.life_thirst=maxi(0,int(person.data.get("life_thirst",0))-int(meal.thirst))
		room().served[str(game.day)+":"+str(person.data.uid)+":"+kind]=state.now()
		life.community.remember(person.data,"lodge_meal:"+str(game.day),"Dergâhta ihtiyacım olduğunda bana ikram ettin.",1)
		if int(meal.hunger)>0: life.conversation_care.on_help(person,"food")
		game.v07_home.react_guest(id,"drink" if int(meal.thirst)>0 else "nod")
	while room().served.size()>128: room().served.erase(room().served.keys()[0])
	room().dirt=minf(100,float(room().dirt)+recipients.size()*2)
	life.conversation.record("hospitality","%d kişiye %s ikram edildi; malzemeler tüketildi." % [recipients.size(),meal.name])
	return result(true,"İkram dağıtıldı.")
func workers() -> Array:
	var found: Array=[]
	for id in audience():
		var person = npc(id)
		if person.data.get("follower",false) and not life.operations.reserved(str(person.data.uid)) and not life.property_links.reserved(person.data): found.append(id)
	return found
func assign_job(id: int, kind: String) -> Dictionary:
	if not is_lodge() or id not in workers() or kind not in ["clean","fuel","bread","water","tea","soup"] or busy(): return result(false,"Burada bulunan, uygun bir mürit ve iş seç.")
	if not room().job.is_empty(): return result(false,"Önce devam eden işi tamamla veya iptal et.")
	for key in books.loans_for(str(npc(id).data.uid)):
		if life.library.data().copies[key].loan.phase!="held": return result(false,"Ziyaretçi önce kitaplık işini bitirsin.")
	if kind=="clean" and float(room().dirt)<=0: return result(false,"Oda zaten temiz.")
	var target: Vector2 = game.v07_home.actor_position
	if kind=="fuel":
		var fireplaces: Array = game.v07_home.furniture.filter(func(item): return str(item.get("behavior",""))=="fireplace" or int(item.get("type",-1))==4)
		if fireplaces.is_empty(): return result(false,"Odada bir şömine gerekiyor.")
		target=Vector2(fireplaces[0].x,fireplaces[0].y)+Vector2(0,60)
	var slot: Vector2 = game.v07_home.seats.free_origin(target+Vector2(50,40))
	var workpoints=preload("res://scripts/life/StudioWorkpoints.gd")
	if workpoints.broken(game.v07_home,["clean"] if kind=="clean" else ["pickup","return","fuel" if kind=="fuel" else "prepare"]): return result(false,"Bir iş noktasının bağlı eşyası silinmiş; Toolkit’ten noktayı düzelt.")
	var stages: Array=workpoints.stages(game.v07_home,kind,slot)
	if MEALS.has(kind):
		stages=preload("res://scripts/life/LodgeServiceRound.gd").plan(self,id,kind,stages)
		if stages.is_empty(): return result(false,"Uygun alıcı yok: görevli hariç misafirler çayı tercih etmiyor, ellerinde bardak var veya son ikramın bekleme süresi dolmadı." if kind=="tea" else "Bu ikrama ihtiyacı olan misafir yok.")
	var previous: Vector2=game.v07_home.guest_positions.get(str(id),game.v07_home.ENTRY)
	for stage in stages:
		var next:=Vector2(stage.x,stage.y)
		if not game.v07_home.walkable(next) or (previous.distance_to(next)>12 and game.v07_home.guest_route(previous,next).is_empty()): return result(false,"Tanımlı iş noktasına ulaşılamıyor; Toolkit uyarısını düzelt.")
		if stage.get("authored",false):
			var seats: Dictionary=game.v07_home.seats.available(true)
			for seat_key in seats:
				if not str(seat_key).begins_with("overflow_") and Vector2(seats[seat_key].x,seats[seat_key].y).distance_to(next)<30: return result(false,"İş noktası oturma/dinleme yeriyle çakışıyor.")
		previous=next
	var first: Dictionary=stages[0]
	room().job={"npc":id,"uid":str(npc(id).data.uid),"kind":kind,"x":first.x,"y":first.y,"facing":first.facing,"seconds":0.0,"travel":0.0,"stages":stages,"stage":0,"applied":false}
	life.conversation.changed.emit()
	return result(true,"Görevli iş yerine yürüyor; vardığında çalışacak.")
func cancel_job() -> void:
	room().job={}
	life.conversation.changed.emit()
func adjust_guests(found: Array) -> Array:
	for guest in guests():
		if not found.any(func(existing): return int(existing.id)==int(guest.id)): found.append(guest)
	if is_lodge(): found=books.adjust(found)
	if not is_lodge() or room().job.is_empty(): return found
	var job: Dictionary=room().job
	for guest in found:
		if int(guest.id)==int(job.npc):
			var at: Vector2=game.v07_home.guest_positions.get(str(int(job.npc)),game.v07_home.ENTRY)
			var moving: bool=at.distance_to(Vector2(job.x,job.y))>12
			var stages: Array=job.get("stages",[])
			var phase: String=str(stages[int(job.get("stage",0))].type) if not stages.is_empty() else "work"
			var action: String=("carry_walk" if int(job.get("stage",0))>0 else "") if moving else ("pickup" if phase in ["pickup","return","collect"] else ("clean" if job.kind=="clean" else "give"))
			if not moving and phase=="return": action="carry_idle"
			if job.kind=="tea": action=str({"pickup":"tea_pickup","carry_walk":"tea_carry","give":"tea_serve"}.get(action,action))
			guest.merge({"x":job.x,"y":job.y,"can_sit":false,"seated":false,"action":"","studio_action":action,"studio_facing":int(job.get("facing",3))},true)
	return found
func tick(delta: float) -> void:
	habits.tick(delta)
	if private_id>=0:
		if not game.inside_home or private_venue!=life.home_id or npc(private_id)==null or npc(private_id).data.get("dead",false) or str(npc(private_id).data.uid)!=str(private_data().get("uid","")): close_private()
	if not is_lodge(): return
	books.tick(delta)
	preload("res://scripts/life/LodgeServiceRound.gd").tick_cups(self,delta)
	if private_wait_seconds>0 and not private_offers.is_empty():
		private_wait_seconds=maxf(0,private_wait_seconds-delta)
		if private_wait_seconds<=0:
			for id in private_offers: life.conversation.leave(id,"Şimdi gitmeliyim; özel görüşmeyi başka zaman yapalım.")
			private_offers=[]
	var job: Dictionary=room().job
	if job.is_empty(): return
	if int(job.npc) not in workers() or str(npc(int(job.npc)).data.uid)!=str(job.uid): cancel_job(); return
	var position: Vector2=game.v07_home.guest_positions.get(str(int(job.npc)),game.v07_home.ENTRY)
	job.travel=float(job.travel)+delta
	if position.distance_to(Vector2(job.x,job.y))>12:
		if float(job.travel)>180: cancel_job(); life.conversation.add_line("Dergâh","Görevli iş yerine ulaşamadı; geçişi kontrol et.")
		return
	job.seconds=float(job.seconds)+delta
	var stages: Array=job.get("stages",[])
	var index: int=int(job.get("stage",0))
	var phase: String=str(stages[index].type) if not stages.is_empty() else "work"
	if phase=="return" and index+1<stages.size() and stages[index+1].type=="collect" and preload("res://scripts/life/LodgeServiceRound.gd").waiting_for_drinks(self): return
	if phase=="collect" and float(room().cups.get(str(stages[index].uid),{}).get("drink_left",0))>0: return
	if float(job.seconds)<(20.0 if phase=="work" else (6.0 if phase=="collect" else 2.0)): return
	if phase=="work" and not job.get("applied",false):
		var kind: String=job.kind
		var outcome: Dictionary=result(true,"Temizlik tamamlandı.")
		if kind=="clean":
			room().dirt=0.0
			for uid in room().cups.keys():
				if float(room().cups[uid].get("drink_left",0))<=0: room().cups.erase(uid)
		elif kind=="fuel":
			outcome=life.storage.consume({"wood":1},life.home_id)
			if outcome.ok: room().fuel=mini(100,int(room().fuel)+3); outcome.reason="Bir odun taşındı; üç sıcak ikramlık yakıt hazır."
		else: outcome=preload("res://scripts/life/LodgeServiceRound.gd").prepare(self,job)
		job.applied=true
		life.conversation.add_line("Dergâh",outcome.reason)
		if not outcome.ok: room().job={}; return
	if phase in ["serve","collect"]:
		preload("res://scripts/life/LodgeServiceRound.gd").visit(self,job,stages[index])
	if index+1<stages.size():
		job.stage=index+1
		preload("res://scripts/life/LodgeServiceRound.gd").refresh_target(self,job,stages[index+1])
		job.x=stages[index+1].x; job.y=stages[index+1].y; job.facing=stages[index+1].facing
		job.seconds=0.0; job.travel=0.0
	else:
		life.conversation.record("hospitality","Görevli servis turunu ve boş toplamayı bitirdi.")
		room().job={}
func intent(id: int, guest: Dictionary) -> String:
	if is_lodge() and not room().job.is_empty() and int(room().job.npc)==id: return "Dergâh görevi · "+{"clean":"temizlik","fuel":"odun taşıma"}.get(str(room().job.kind),"ikram")
	if id==private_id: return "Özel görüşme"
	if guest.get("leaving_worship",false): return "Evine dönüyor"
	if id in life.conversation.waiting(): return "Söz istiyor"
	var at: Vector2=game.v07_home.guest_positions.get(str(id),game.v07_home.ENTRY)
	if at.distance_to(Vector2(guest.x,guest.y))>8: return "Dinleme yerine gidiyor"
	return "Oturarak dinliyor" if guest.get("seated",false) else "Ayakta dinliyor"
