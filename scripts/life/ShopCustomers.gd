extends "res://scripts/life/LifeService.gd"
## Short physical visits are transient; completed purchases use existing saved ledger.
var active: Dictionary={}
func key(person) -> String: return str(person.data.get("uid",person.data.id))
func contains(person) -> bool: return active.has(key(person))
func contains_shop(person, shop: String) -> bool:
	return contains(person) and active[key(person)].shop==shop
func entrance(door: Dictionary) -> Vector2:
	var origin=life.visits.door_point(door)
	var best=origin+Vector2(0,35)
	var distance=INF
	var nav=game.world.nav_grid
	for x in range(-3,4):
		for y in range(0,4):
			var cell=Vector2i(origin/32)+Vector2i(x,y)
			var candidate=Vector2(cell)*32+Vector2(16,16)
			if candidate.distance_to(origin)<48 or candidate.distance_to(origin)>110 or not nav.is_in_boundsv(cell) or nav.is_point_solid(cell): continue
			var score=candidate.distance_squared_to(origin+Vector2(0,35))
			if score<distance: best=candidate; distance=score
	return best
func begin(person, shop: String) -> bool:
	var door: Dictionary=life.visits.shop_door(shop)
	if door.is_empty() or not life.visits.shop_access(shop).ok: return false
	if person.position.distance_to(entrance(door))>14: return false
	if contains(person): return true
	var count:=0
	var slots=[]
	for visit in active.values():
		if visit.shop==shop:
			count+=1
			slots.append(int(visit.slot))
	if count>=4: return false
	var slot:=0
	while slot in slots: slot+=1
	active[key(person)]={"person":person,"shop":shop,"door":entrance(door),"elapsed":0.0,"bought":false,"slot":slot}
	person.move_mode="shop_visit"
	person.public_seat_requested=false
	person.visible=false
	person.data.daily_action="shopping"
	return true
func finish(identifier: String) -> void:
	var visit: Dictionary=active[identifier]
	var person=visit.person
	if not is_instance_valid(person): active.erase(identifier); return
	var exit_at: Vector2=visit.door
	var available=false
	for offset in [Vector2.ZERO,Vector2(32,0),Vector2(-32,0),Vector2(0,32)]:
		var candidate: Vector2=visit.door+offset
		var cell=Vector2i(candidate/32)
		if not game.world.nav_grid.is_in_boundsv(cell) or game.world.nav_grid.is_point_solid(cell): continue
		var occupied=false
		for other in game.villagers:
			if other!=person and other.visible and other.position.distance_to(candidate)<30: occupied=true; break
		if not occupied: exit_at=candidate; available=true; break
	if not available: return
	active.erase(identifier)
	person.position=exit_at
	person.visible=not person.data.get("dead",false)
	if person.move_mode=="shop_visit": person.move_mode="routine"
	person.data.daily_shop_attempt=int(state.now()/1440)
func tick(delta: float) -> void:
	for identifier in active.keys():
		var visit: Dictionary=active[identifier]
		var person=visit.person
		if not is_instance_valid(person): active.erase(identifier); continue
		if person.move_mode!="shop_visit" or not life.visits.shop_access(visit.shop).ok or person.data.get("dead",false): finish(identifier); continue
		visit.elapsed+=maxf(0,delta)
		if float(visit.elapsed)>=6 and not visit.bought:
			visit.bought=true
			life.daily.purchase(person,visit.shop)
		if float(visit.elapsed)>=16: finish(identifier)
func room_people(shop: String) -> Array:
	var result=[]
	for visit in active.values():
		if visit.shop!=shop: continue
		var entry=Vector2(640,555)
		var counter=Vector2(510+int(visit.slot)*70,440)
		var t=float(visit.elapsed)
		var at=entry.lerp(counter,clampf(t/6.0,0,1)) if t<10 else counter.lerp(entry,clampf((t-10)/6.0,0,1))
		result.append({"person":visit.person,"position":at,"walking":t<6 or t>=10,"facing":3 if t<10 else 0,"elapsed":t})
	return result
