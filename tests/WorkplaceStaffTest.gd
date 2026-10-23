extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(value: bool, message: String) -> void:
	if not value: failures.append(message)
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	for person in game.villagers: person.set_process(false)
	var staff = game.life.get("workplace_staff")
	check(staff!=null,"workplace staffing service exists")
	if staff!=null:
		var visits = game.life.visits
		var id := "karakuyu.butcher"
		var door: Dictionary = visits.doors[id]
		var owner = visits.resident(door)
		var candidates: Array = []
		for person in game.villagers:
			if person!=owner and not staff.has_contract(person.data): candidates.append(person)
		check(candidates.size()>=3,"fixture has independent jobseekers")
		if candidates.size()>=3:
			for person in candidates:
				person.data.employment = "unemployed"
				person.data.age = 25
				person.data.dead = false
				person.data.erase("business_id")
			var worker = candidates[0]
			check(staff.hire(id,int(worker.data.id)).ok,"jobseeker fills real vacancy")
			check(staff.hire(id,int(candidates[1].data.id)).ok,"second employee hired separately from owner")
			check(not staff.hire(id,int(candidates[2].data.id)).ok,"two employee capacity excludes third")
			check(not staff.hire("karakuyu.smith",int(worker.data.id)).ok,"second job rejected")
			check(not staff.hire(id,int(owner.data.id)).ok,"owner cannot become employee")
			staff.register(id,"karakuyu",int(owner.data.id),"butcher",3)
			check(staff.hire(id,int(candidates[2].data.id)).ok,"configured third employee slot is usable")
			candidates[2].position = Vector2(-500,-500)
			game.minute = 600
			owner.position = visits.door_point(door)+Vector2(500,0)
			worker.position = visits.door_point(door)
			worker.data.inside = false
			worker.move_mode = "work"
			worker.data.life_statuses.clear()
			check(visits.shop_access(id).ok,"present employee opens shop while owner away")
			var before: int = int(worker.data.money)
			owner.data.money = 1
			staff.record_hour(worker,10)
			check(int(worker.data.money)==before+1 and int(owner.data.money)==0,"worked wage transfers only available employer funds")
			staff.record_hour(worker,10)
			check(int(worker.data.money)==before+1,"same hour does not pay twice")
			owner.data.money = 20
			worker.position += Vector2(500,0)
			game.minute = 660
			staff.record_hour(worker,11)
			check(int(worker.data.money)==before+1,"absent worker earns no wage")
			candidates[1].position = worker.position
			check(not visits.shop_access(id).ok,"all staff absent blocks remote sale")
			var cash: int = int(worker.data.money)
			worker.data.work_units = 8
			worker.data.effective_work = 8.0
			game._daily_economy()
			check(int(worker.data.money)==maxi(0,cash-6-int(worker.data.id)%7),"daily generic wages cannot mint a second employee salary")
			before = int(worker.data.money)-1
			var saved: Dictionary = staff.data().duplicate(true)
			check(load("res://scripts/life/WorkplaceStaffSchema.gd").valid(saved),"valid staffing save")
			var invalid: Dictionary = saved.duplicate(true)
			invalid.shops[id].workers[str(worker.data.id)].last_hour = -2
			check(not load("res://scripts/life/WorkplaceStaffSchema.gd").valid(invalid),"invalid wage replay cursor rejected")
			var old: Dictionary = game.life.state.snapshot()
			old.living.erase("workplace_staff")
			check(load("res://scripts/life/LifeState.gd").new().restore(old).is_empty(),"old saves without staffing remain valid")
			game.life.state.data.living.workplace_staff = saved
			game._save_game()
			game._load_game()
			check(staff.is_employee(worker.data),"employee contract survives actual save/load numeric IDs")
			worker.position = visits.door_point(door)
			game.minute = 600
			staff.record_hour(worker,10)
			check(int(worker.data.money)==before+1,"reload cannot replay paid hour")
			game.day += 1
			game.weather = "Açık"
			owner.data.money = 10
			worker.move_mode = "work"
			worker.data.inside = false
			worker.data.life_statuses.clear()
			var ordinary = candidates[-1]
			ordinary.data.employment = "employed"
			ordinary.data.inside = false
			ordinary.move_mode = "work"
			ordinary.data.work_units = 0
			var shift_cash: int = int(worker.data.money)
			for hour in [8,17,18]:
				game.minute = hour*60
				game._hourly_simulation(hour)
				shift_cash += 1
				check(int(worker.data.money)==shift_cash,"actual hourly simulation pays advertised shift hour "+str(hour))
				game._hourly_simulation(hour)
				check(int(worker.data.money)==shift_cash,"actual hourly simulation never double pays shift hour "+str(hour))
			game.minute = 19*60
			game._hourly_simulation(19)
			check(int(worker.data.money)==shift_cash,"closed shift hour pays no wages")
			check(int(ordinary.data.work_units)==0,"ordinary jobs still exclude shop-only shift hours")
			game.minute = 9*60
			game._hourly_simulation(9)
			check(int(ordinary.data.work_units)==1,"ordinary jobs retain their 09:00 work credit")
			owner.data.dead = true
			visits.configure_region()
			check(int(visits.doors[id].owner_id)==int(owner.data.id),"death never silently reassigns ownership")
	game.queue_free()
	await process_frame
	if failures.is_empty(): print("PASS WorkplaceStaffTest")
	else:
		for failure in failures: push_error(failure)
	quit(0 if failures.is_empty() else 1)
