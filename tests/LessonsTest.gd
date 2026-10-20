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
	var life = game.life
	check(life.get("lessons")!=null,"lesson module")
	if life.get("lessons")!=null:
		game.coins = 500
		game._v07_action("home_buy",{})
		game._v07_enter_home()
		check(life.lessons.study("faith").ok,"library study")
		check(not life.lessons.study("faith").ok,"same study cannot farm")
		var outcome: Dictionary = life.lessons.schedule("faith","12:00",0,life.home_id)
		check(outcome.ok,"lesson scheduled")
		if outcome.ok:
			var meeting: Dictionary = life.state.data.meetings[outcome.id]
			meeting.attendee_ids = [0]
			meeting.teaching_minutes = 60
			meeting.student_minutes = {"0":60,"1":5}
			meeting.attendee_ids = [0,1]
			meeting.status = "finished"
			meeting.leader_present = true
			life.lessons.advance(life.state.now(),life.state.now())
			check(int(game.villagers[0].data.get("education",{}).get("faith",0))==5,"student learns")
			check(int(game.villagers[1].data.get("education",{}).get("faith",0))==0,"late student needs actual attendance")
			var taught: int = life.lessons.data().taught
			life.lessons.advance(life.state.now(),life.state.now())
			check(life.lessons.data().taught==taught,"lesson result once")
			var validator = load("res://scripts/life/LifeState.gd").new()
			check(validator.restore(life.state.snapshot()).is_empty(),"lesson state saves")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("LessonsTest PASS")
	quit(0 if failures.is_empty() else 1)
