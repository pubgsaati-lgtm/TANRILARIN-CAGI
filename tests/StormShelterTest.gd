extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var service = game.life.seasonal
	var person = game.villagers[0]
	game.climate.rain = 0.84
	game.climate.wind = 0.60
	game.minute = 720
	person.move_mode = "routine"
	person.data.inside = false
	person.visible = true
	service.record(person.data).cold = 0
	check(service.route(person),"heavy rain must route healthy citizens before cold warning")
	check(person.move_mode=="home","housed citizen returns home")
	for property in game.life.state.data.properties.values(): property.residents.erase(int(person.data.id))
	person.data.money = 0
	person.move_mode = "routine"
	person.data.inside = false
	check(service.route(person),"homeless citizen gets free shelter")
	var venue: String = service.record(person.data).shelter
	check(venue=="karakuyu.native_han","homeless citizen uses inn dormitory")
	var inn: Dictionary = game.life.state.data.properties.get(venue,{})
	check(inn.get("layout",[]).filter(func(item): return int(item.get("type",-1))==0).size()>=4,"inn has actual beds")
	person.position = person.destination
	service.route(person)
	check(not person.visible and person.data.get("inside",false),"arrived guest enters instead of standing outside")
	check(person.data.get("shelter_venue","")==venue,"temporary shelter preserves actual building identity")
	game.inside_home = true
	game.life.home_id = venue
	check(service.guests().any(func(guest): return int(guest.id)==int(person.data.id)),"sheltered citizen appears inside inn")
	var fuel: int = int(inn.shelter_fuel)
	check(service.heated(venue,[],1000),"public stove can consume shared fuel")
	check(int(inn.shelter_fuel)==fuel-1,"stove consumes finite fuel")
	service.ensure_dormitories()
	check(int(inn.shelter_fuel)==fuel-1,"setup does not replenish fuel")
	check(service.heated(venue,[],1001) and int(inn.shelter_fuel)==fuel-1,"one fire heats all guests without duplicate fuel use")
	check(load("res://scripts/life/SeasonalSurvivalSchema.gd").validate(service.data()).is_empty(),"shelter state validates for saves")
	var entered_at: Vector2 = person.position
	person.sync_after_load()
	check(person.position.distance_to(entered_at)<1,"load restores inn entrance, not former home")
	game.climate.rain = 0
	game.climate.wind = 0
	service.record(person.data).cold = 0
	# Homeless people retain a bed overnight; clear weather daytime permits exit.
	service.route(person)
	check(person.visible and not person.data.get("inside",false),"guest can leave after storm")
	check(person.position.distance_to(entered_at)<1,"guest exits through inn door, never teleports home")
	game.minute = 1320
	check(service.route(person),"homeless person may stay overnight without storm")
	var reservations: Dictionary = service.data().people.duplicate(true)
	service.data().people.clear()
	for index in range(8):
		var reservation: Dictionary = load("res://scripts/life/SeasonalSurvivalSchema.gd").person()
		reservation.shelter = venue
		service.data().people["capacity:"+str(index)] = reservation
	check(not service.vacancy(venue,person.data),"eight reserved beds prevent overbooking")
	service.data().people = reservations
	if DisplayServer.get_name()!="headless":
		game.home_owned = true
		game._v07_enter_home()
		game.life.home_id = venue
		game.v07_home.configure(inn.layout,false)
		game.v07_home.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.test-runs/inn-shelter.png")
	game.free()
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("StormShelterTest PASS")
	quit(0 if failures.is_empty() else 1)
