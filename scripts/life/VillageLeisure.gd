extends "res://scripts/life/LifeService.gd"
## Reservations are transient and derived from actual destinations; no save migration.
var chat_clock:=0.0
var areas_override: Array=[]
func areas() -> Array:
	if not areas_override.is_empty(): return areas_override
	var result=[]
	for plot in preload("res://scripts/life/WorldEditor.gd").read_document().get("housing_zones",{}).get(state.data.region_id,[]):
		if plot.get("purpose","housing")=="social": result.append(Rect2(plot.x,plot.y,plot.width,plot.height))
	return result
func tick(delta: float) -> void:
	chat_clock+=delta
	if chat_clock<22 or game.sermon_step!=-1: return
	chat_clock=0
	var ready=[]
	for person in game.villagers:
		if person.visible and person.move_mode=="market" and person.data.get("daily_action","")=="leisure" and person.position.distance_to(person.destination)<8: ready.append(person)
	for person in ready:
		for other in ready:
			if other==person or person.position.distance_to(other.position)>115: continue
			var lines=["Bugün köy pek sakin.","İşler bitince biraz soluklanmak iyi geliyor.","Yarın pazara uğrayacak mısın?"]
			person.say(lines[posmod(int(person.data.id)+int(state.now()),lines.size())])
			other.say("Biraz oturup konuşalım.")
			return
func route(person) -> bool:
	var occupied: Array[Vector2] = []
	for other in game.villagers:
		if other!=person and other.visible and other.public_seat_requested and other.move_mode=="market":
			occupied.append(other.destination)
	var regions=areas()
	var seats: Array[Vector2] = game.world.public_seats()
	if not regions.is_empty(): seats=seats.filter(func(at): return regions.any(func(area): return area.has_point(at)))
	var chosen := Vector2.INF
	if person.public_seat_requested and person.destination in seats and person.destination not in occupied:
		chosen=person.destination
	else:
		for seat in seats:
			var cell=Vector2i(int(seat.x/32),int(seat.y/32))
			if seat in occupied: continue
			if game.world.nav_grid!=null and (not game.world.nav_grid.is_in_boundsv(cell) or game.world.nav_grid.is_point_solid(cell)): continue
			chosen=seat
			break
	if chosen==Vector2.INF:
		var target=game.world.park_standing_spot(int(person.data.id)+10)
		if not regions.is_empty():
			target=Vector2.INF
			var area: Rect2=regions[posmod(int(person.data.id),regions.size())].grow(-24)
			var points=[]
			for y in range(int(area.position.y),int(area.end.y),40):
				for x in range(int(area.position.x),int(area.end.x),40): points.append(Vector2(x,y))
			for n in range(points.size()):
				var at: Vector2=points[(n+int(person.data.id))%points.size()]
				var cell=Vector2i(at/32)
				if not game.world.nav_grid.is_in_boundsv(cell) or game.world.nav_grid.is_point_solid(cell): continue
				if game.villagers.any(func(other): return other!=person and other.visible and other.move_mode=="market" and other.destination.distance_to(at)<32): continue
				if person.position.distance_to(at)>8 and game.world.find_route(person.position,at).is_empty(): continue
				target=at; break
			if target==Vector2.INF: return false
		person.go_to(target,"market")
		person.public_seat_requested=false
	else:
		person.go_to(chosen,"market")
		person.public_seat_requested=true
		person.public_seat_facing=3 if chosen.y>=1100 else 0
	person.data.daily_action="leisure"
	return true
