extends "res://scripts/life/LifeService.gd"
## Reservations are transient and derived from actual destinations; no save migration.
func route(person) -> bool:
	var occupied: Array[Vector2] = []
	for other in game.villagers:
		if other!=person and other.visible and other.public_seat_requested and other.move_mode=="market":
			occupied.append(other.destination)
	var seats: Array[Vector2] = game.world.public_seats()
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
		person.go_to(game.world.park_standing_spot(int(person.data.id)+10),"market")
		person.public_seat_requested=false
	else:
		person.go_to(chosen,"market")
		person.public_seat_requested=true
		person.public_seat_facing=3 if chosen.y>=1100 else 0
	person.data.daily_action="leisure"
	return true
