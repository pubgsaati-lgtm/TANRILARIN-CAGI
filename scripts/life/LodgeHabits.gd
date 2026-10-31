extends "res://scripts/life/LifeService.gd"
## Bounded, saved social consequences; no rewards for repeated button presses.
var reactions: Dictionary:
	get: return data().reactions
func data() -> Dictionary:
	var root=life.community.data()
	if not root.has("lodge_habits"): root.lodge_habits={"regulars":{},"referrals":[],"confidence":[]}
	if not root.lodge_habits.has("reactions"): root.lodge_habits.reactions={}
	return root.lodge_habits
func regular(profile: Dictionary) -> Dictionary:
	var key=str(life.home_id)+"|"+str(profile.uid)
	var records: Dictionary=data().regulars
	if not records.has(key):
		while records.size()>=128: records.erase(records.keys()[0])
		records[key]={"day":-1,"visits":0,"seat":"","mood":"neutral","referred_day":-1}
	return records[key]
func arrived(id: int) -> void:
	var person=npc(id)
	if person==null or not life.lodge.is_lodge(): return
	var record=regular(person.data)
	if int(record.day)==int(game.day): return
	record.day=int(game.day); record.visits=mini(10000,int(record.visits)+1)
	if record.visits>=2: life.conversation.social.enqueue(id,"Yine uğradım; buradaki sohbeti merak ettim.")
func remember_seat(id: int, seat: String) -> void:
	var person=npc(id)
	if person==null or not life.lodge.is_lodge(): return
	var record=regular(person.data)
	if record.seat.is_empty(): record.seat=seat
func score(profile: Dictionary, key: String, slots: Dictionary, reservations: Dictionary) -> float:
	var slot: Dictionary=slots[key]
	var score_value=preload("res://scripts/life/LodgeSocial.gd").seat_score(profile,state.data.known_people.get(str(profile.uid),false),slot,game.v07_home.actor_position)
	var record=regular(profile)
	if int(record.visits)>=2 and record.seat==key: score_value-=180
	var at=Vector2(slot.x,slot.y)
	for occupied in reservations:
		if not slots.has(occupied): continue
		var other=npc(int(reservations[occupied]))
		if other==null: continue
		var affinity=life.social_life.affinity(profile,other.data)
		var distance=at.distance_to(Vector2(slots[occupied].x,slots[occupied].y))
		if affinity>=20: score_value+=minf(distance,400)*0.5
		elif affinity<=-20 and distance<160: score_value+=500
	return score_value
static func preference(profile: Dictionary) -> String:
	return str(profile.get("drink_preference","water" if posmod(str(profile.get("uid","")).hash(),5)==0 else "tea"))
static func accepts(profile: Dictionary, kind: String) -> bool:
	if kind in ["bread","soup"]: return int(profile.get("life_hunger",0))>=25
	if int(profile.get("life_thirst",0))<20: return false
	return kind=="water" or (kind=="tea" and preference(profile)=="tea")
func response(id: int, trust: int, text: String) -> void:
	var person=npc(id)
	if person==null: return
	var record=regular(person.data)
	record.mood="pleased" if trust>0 else ("angry" if trust<0 and (int(person.data.get("anger",0))>=40 or int(person.data.get("doubt",0))>=60) else "curious")
	record.response_day=int(game.day)
	record.response_topic=str(life.conversation.data().topic)
	reactions[str(id)]={"uid":str(person.data.uid),"mood":record.mood,"wait":8.0,"venue":life.home_id}
	if life.lodge.private_id>=0: confidence(id,text)
func tick(delta: float) -> void:
	for key in reactions.keys():
		var event: Dictionary=reactions[key]
		if not game.inside_home or life.home_id!=event.venue: reactions.erase(key); continue
		event.wait=maxf(0,float(event.wait)-delta)
		if event.wait>0 or life.conversation.player_speaking() or life.conversation.social.remaining>0: continue
		var person=npc(int(key))
		if person!=null and str(person.data.uid)==event.uid and int(key) in life.conversation.audience():
			if event.mood=="angry": life.conversation.leave(int(key),"Bu cevaptan rahatsız oldum. Şimdilik ayrılıyorum.")
			elif event.mood=="curious": life.conversation.social.enqueue(int(key),"Bu konuda hâlâ sorularım var; biraz daha dinleyeceğim.")
			else: life.conversation.social.enqueue(int(key),"Sohbetten sonra biraz daha kalıp düşünmek istiyorum.")
		reactions.erase(key)
func leaving(id: int) -> void:
	var person=npc(id)
	if person==null or not life.lodge.is_lodge() or life.lodge.private_id>=0: return
	var record=regular(person.data)
	if record.mood!="pleased" or int(person.data.get("trust",0))<60 or int(record.referred_day)>=int(game.day)-6: return
	for other in game.villagers:
		if other==person or other.data.get("dead",false) or int(other.data.get("hostility",0))>=60: continue
		if life.social_life.affinity(person.data,other.data)<20: continue
		if data().referrals.any(func(r): return r.friend==str(other.data.uid)): continue
		if data().referrals.size()>=16: return
		data().referrals.append({"host":str(person.data.uid),"friend":str(other.data.uid),"region":state.data.region_id,"venue":life.home_id,"due":state.now()+1440,"retry":0.0})
		record.referred_day=int(game.day)
		life.conversation.add_line(str(person.data.name),"Bir dahaki gelişimde bir arkadaşımı da davet edeceğim.")
		return
func due_referral() -> Dictionary:
	for referral in data().referrals.duplicate():
		if state.now()>float(referral.due)+7*1440: data().referrals.erase(referral); continue
		if referral.region!=state.data.region_id or referral.venue!=life.home_id or state.now()<float(referral.due) or state.now()<float(referral.retry): continue
		var host=null
		var friend=null
		for person in game.villagers:
			if str(person.data.uid)==referral.host: host=person
			if str(person.data.uid)==referral.friend: friend=person
		if host==null or friend==null or host.data.get("dead",false) or friend.data.get("dead",false): data().referrals.erase(referral); continue
		if int(host.data.get("trust",0))<50 or life.social_life.affinity(host.data,friend.data)<20 or regular(host.data).mood=="angry": data().referrals.erase(referral); continue
		if life.home_visitors.available(host) and life.home_visitors.available(friend,true): return referral
	return {}
func visit_reason(person) -> String:
	for key in life.lodge.books.loans_for(str(person.data.uid)):
		if state.now()>=float(life.library.data().copies[key].loan.due): return "Ödünç aldığım kitabı geri getirdim."
	var needs: Dictionary=life.requests.describe(int(person.data.id))
	if needs.get("health",false): return "Sağlığımla ilgili yardım istemeye geldim."
	if int(needs.get("food",0))>=25 or int(needs.get("money",0))>0: return "Bir ihtiyacımı seninle konuşabilir miyim?"
	if int(person.data.get("doubt",0))>=50: return "Geçen sohbetimizle ilgili bir itirazım var."
	return "Biraz sohbet etmek için uğradım."
func confidence(id: int, text: String) -> void:
	var home=game.v07_home
	var at: Vector2=home.guest_positions.get(str(id),home.ENTRY)
	var witnesses: Array=[]
	for key in home.guest_positions:
		if int(key)==id or home.guest_positions[key].distance_to(at)>100: continue
		if not overhear(home,at,home.guest_positions[key]): continue
		var witness=npc(int(key))
		if witness!=null and not witness.data.get("dead",false): witnesses.append(str(witness.data.uid))
	if witnesses.is_empty(): return
	while data().confidence.size()>=32: data().confidence.pop_front()
	data().confidence.append({"speaker":str(npc(id).data.uid),"witnesses":witnesses,"heard":[],"text":text.substr(0,180),"day":int(game.day)})
func share(first, second) -> void:
	if game.inside_home or not first.visible or not second.visible or first.position.distance_to(second.position)>90: return
	for event in data().confidence:
		if int(game.day)-int(event.day)>7 or str(first.data.uid) not in event.witnesses or str(second.data.uid) in event.heard or str(second.data.uid)==event.speaker or event.heard.size()>=16: continue
		if int(first.data.get("doubt",0))<40 and int(first.data.get("hostility",0))<30: continue
		event.heard.append(str(second.data.uid))
		life.community.remember(second.data,"overheard:"+event.speaker+":"+str(event.day),"Bir tanık özel görüşmede şunu duyduğunu söyledi: "+event.text,0)
		first.say("Bir konuşmaya kulak misafiri oldum...",3)
		return

static func overhear(home, origin: Vector2, target: Vector2) -> bool:
	for wall in home.interior_walls():
		if wall.has_point(origin) or wall.has_point(target): return false
		var corners=[wall.position,Vector2(wall.end.x,wall.position.y),wall.end,Vector2(wall.position.x,wall.end.y)]
		for i in range(4):
			if Geometry2D.segment_intersects_segment(origin,target,corners[i],corners[(i+1)%4])!=null: return false
	var steps=maxi(1,int(ceil(origin.distance_to(target)/8)))
	for i in range(steps+1):
		if home.life.interiors.stroke_blocked(str(home.life.home_id),origin.lerp(target,float(i)/steps)): return false
	return true

func followup(person) -> Dictionary:
	var record=regular(person.data)
	var topic=str(life.conversation.data().topic)
	if record.mood!="curious" or int(record.get("response_day",-1))!=int(game.day) or record.get("response_topic","")!=topic or topic not in ["faith","own","mercy","justice","evidence"]: return {}
	return {"id":"clarify:"+topic,"question":"Bu yorumun dayanağını birlikte inceleyebilir miyiz? Hâlâ ikna olmadım.","answers":[{"text":"Sorunu birlikte inceleyelim; bilmediğim yerde kesin konuşmayacağım.","trust":1,"interest":1,"doubt":-1,"reply":"Sorumu ciddiye alman iyi oldu. Araştırıp düşünmeye devam edeceğim."},{"text":"Soru sormanı istemiyorum; kabul etmelisin.","trust":-2,"interest":-2,"doubt":3,"reply":"Sorgulamama izin vermemen beni rahatsız ediyor."}]}
