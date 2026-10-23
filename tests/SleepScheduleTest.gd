extends SceneTree

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(value: bool, message: String) -> void:
	if not value: failures.append(message)

func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var life = game.life
	check(life.get("sleeping") != null,"sleep module exists")
	if life.get("sleeping") != null:
		game.home_owned = true
		var home: Dictionary = life.state.data.properties["karakuyu.founder_home"]
		home.owners = [-1]
		home.built = true
		game._v07_enter_home()
		var before: float = life.state.now()
		game.stamina = 0
		check(not life.sleeping.hours(0).ok,"zero sleep rejected")
		check(not life.sleeping.hours(25).ok,"unbounded skip rejected")
		check(life.sleeping.hours(1,false).ok,"one hour sleep")
		check(is_equal_approx(life.state.now(),before+60),"shared clock advances")
		check(game.stamina > 0 and game.stamina < 100,"recovery proportional to duration")
		var meeting: Dictionary = life.messages.schedule(life.state.data.region_id,life.state.now()+90,30)
		check(meeting.ok,"alarm fixture: "+str(meeting))
		before = life.state.now()
		check(life.sleeping.hours(8,true).ok,"alarm sleep")
		check(is_equal_approx(life.state.now(),before+60),"alarm wakes 30 minutes before meeting")
		before = life.state.now()
		check(not life.sleeping.hours(8,true).ok,"imminent meeting prevents oversleep")
		check(is_equal_approx(life.state.now(),before),"rejected sleep does not advance")
		check(not life.sleeping.until_clock("25:12").ok,"invalid clock")
		game.game_over = true
		game.player_hp = 0
		check(not life.sleeping.hours(1,false).ok,"dead cannot sleep")
		check(game.player_hp == 0,"sleep cannot resurrect")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("SleepScheduleTest PASS")
	quit(0 if failures.is_empty() else 1)
