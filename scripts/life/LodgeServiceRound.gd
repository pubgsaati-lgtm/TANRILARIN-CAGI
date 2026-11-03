extends RefCounted
## A saved route: prepare once, visit each guest, collect used cups, return.
static func plan(lodge, worker: int, kind: String, stages: Array) -> Array:
	var meal: Dictionary=lodge.MEALS[kind]
	var deliveries: Array=[]
	for id in lodge.audience():
		if id==worker: continue
		var person=lodge.npc(id)
		var key=str(lodge.game.day)+":"+str(person.data.uid)+":"+kind
		if lodge.room().served.has(key) and lodge.state.now()-float(lodge.room().served[key])<120: continue
		if not lodge.habits.accepts(person.data,kind):
			if kind=="tea" and int(person.data.get("life_thirst",0))>=20: lodge.life.conversation.social.enqueue(id,"Teşekkür ederim, çay yerine su tercih ederim.")
			continue
		var at: Vector2=lodge.game.v07_home.guest_positions.get(str(id),lodge.game.v07_home.ENTRY)
		var point: Vector2=approach(lodge,worker,id,at)
		deliveries.append({"type":"serve","id":id,"uid":str(person.data.uid),"receipt":key,"x":point.x,"y":point.y,"facing":3,"done":false})
		if deliveries.size()>=32: break
	if deliveries.is_empty(): return []
	var route: Array=[]
	var back: Dictionary={}
	for stage in stages:
		if stage.type=="return": back=stage
		else: route.append(stage)
	if back.is_empty():
		back=route[0].duplicate(true)
		back.type="return"
	route.append_array(deliveries)
	if int(meal.thirst)>0:
		route.append(back.duplicate(true))
		for delivery in deliveries:
			var collect: Dictionary=delivery.duplicate(true)
			collect.type="collect"
			route.append(collect)
	route.append(back)
	return route

static func prepare(lodge, job: Dictionary) -> Dictionary:
	var meal: Dictionary=lodge.MEALS[job.kind]
	if job.kind in ["tea","soup"] and int(lodge.room().fuel)<=0: return lodge.result(false,"Sıcak ikram için yakıt gerekli.")
	var count=0
	for stage in job.get("stages",[]):
		if stage.type=="serve": count+=1
	# Jobs from older saves have only pickup/work/return; finish their original transaction.
	if count==0: return lodge.serve(str(job.kind))
	var costs: Dictionary=meal.cost.duplicate()
	for item in costs: costs[item]=int(costs[item])*count
	var paid: Dictionary=lodge.life.storage.consume(costs,lodge.life.home_id)
	if not paid.ok: return paid
	if job.kind in ["tea","soup"]: lodge.room().fuel-=1
	return lodge.result(true,"İkram hazır; görevli misafirlere tek tek götürüyor.")

static func visit(lodge, job: Dictionary, stage: Dictionary) -> void:
	if stage.get("done",false): return
	if stage.type=="collect" and float(lodge.room().cups.get(str(stage.uid),{}).get("drink_left",0))>0: return
	stage.done=true
	var cups: Dictionary=lodge.room().cups
	if stage.type=="collect":
		cups.erase(str(stage.uid))
		return
	var person=lodge.npc(int(stage.id))
	if person==null or str(person.data.uid)!=str(stage.uid) or int(stage.id) not in lodge.audience(): return
	var at: Vector2=lodge.game.v07_home.guest_positions.get(str(stage.id),Vector2(-1000,-1000))
	if at.distance_to(Vector2(job.x,job.y))>100: return
	if not lodge.habits.accepts(person.data,str(job.kind)): return
	# Receipt remains authoritative after save/load; no second reward or portion.
	if lodge.room().served.has(stage.receipt) and lodge.state.now()-float(lodge.room().served[stage.receipt])<120: return
	var meal: Dictionary=lodge.MEALS[job.kind]
	lodge.room().served[stage.receipt]=lodge.state.now()
	while lodge.room().served.size()>128: lodge.room().served.erase(lodge.room().served.keys()[0])
	person.data.life_hunger=maxi(0,int(person.data.get("life_hunger",0))-int(meal.hunger))
	person.data.life_thirst=maxi(0,int(person.data.get("life_thirst",0))-int(meal.thirst))
	if int(meal.thirst)>0:
		var placed: Vector2=preload("res://scripts/visual/LodgeTeaProps.gd").placement(lodge.game.v07_home,at)
		cups[str(stage.uid)]={"x":placed.x,"y":placed.y,"drink_left":90.0,"sip_left":18.0,"id":int(stage.id)}
	lodge.life.community.remember(person.data,"lodge_meal:"+str(lodge.game.day),"İhtiyacım olduğunda yanıma gelip ikram ettin.",1)
	if int(meal.hunger)>0: lodge.life.conversation_care.on_help(person,"food")
	lodge.game.v07_home.react_guest(int(stage.id),"drink" if int(meal.thirst)>0 else "nod")
	lodge.room().dirt=minf(100,float(lodge.room().dirt)+2)

static func approach(lodge, worker: int, recipient: int, fallback: Vector2) -> Vector2:
	var home=lodge.game.v07_home
	var at: Vector2=home.guest_positions.get(str(recipient),fallback)
	var origin: Vector2=home.guest_positions.get(str(worker),home.ENTRY)
	for offset in [Vector2(0,56),Vector2(56,0),Vector2(-56,0),Vector2(0,-56),Vector2(42,42),Vector2(-42,42),Vector2(42,-42),Vector2(-42,-42),Vector2(0,76)]:
		var candidate: Vector2=at+offset
		if home.guest_step_clear(str(worker),candidate) and (origin.distance_to(candidate)<=12 or not home.guest_route(origin,candidate,str(worker)).is_empty()): return candidate
	return home.seats.free_origin(at+Vector2(0,56))
static func refresh_target(lodge, job: Dictionary, stage: Dictionary) -> void:
	if stage.type not in ["serve","collect"]: return
	var fallback=Vector2(stage.x,stage.y)
	var recipient=int(stage.id)
	if stage.type=="collect":
		var cup: Dictionary=lodge.room().cups.get(str(stage.uid),{})
		if not cup.is_empty(): fallback=Vector2(cup.x,cup.y)
		recipient=-1
	var point=approach(lodge,int(job.npc),recipient,fallback)
	stage.x=point.x
	stage.y=point.y

static func tick_cups(lodge, delta: float) -> void:
	for uid in lodge.room().cups:
		var cup: Dictionary=lodge.room().cups[uid]
		var left=float(cup.get("drink_left",0))
		if left<=0: continue
		var id=int(cup.get("id",-1))
		var person=lodge.npc(id)
		if person==null or str(person.data.uid)!=str(uid) or id not in lodge.audience():
			cup.drink_left=0.0
			continue
		cup.drink_left=maxf(0,left-maxf(0,delta))
		cup.sip_left=float(cup.get("sip_left",18))-maxf(0,delta)
		if cup.sip_left<=0:
			lodge.game.v07_home.react_guest(id,"drink")
			cup.sip_left=18.0
static func waiting_for_drinks(lodge) -> bool:
	for cup in lodge.room().cups.values():
		if float(cup.get("drink_left",0))>0: return true
	return false
