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
	check(life.get("worship")!=null and life.get("career")!=null,"worship and career modules")
	if life.get("worship")!=null and life.get("career")!=null:
		game.coins = 500
		game._v07_action("home_buy",{})
		game._v07_enter_home()
		life.state.data.properties[life.home_id].building_kind = "mescit"
		# Exercise an explicitly configured private venue, independently of the
		# native public mosque now installed in every fresh game.
		life.worship.data().venues.clear()
		life.worship.data().planned.clear()
		life.state.data.meetings.clear()
		check(life.worship.enable(life.home_id).ok,"worship schedule enabled")
		var count: int = life.state.data.meetings.size()
		check(count>=5,"five daily worship times generated")
		life.worship.advance(life.state.now(),life.state.now())
		check(life.state.data.meetings.size()==count,"calendar idempotent")
		life.lessons.data().knowledge.faith = 30
		life.lessons.data().taught = 3
		game.respect = 50
		var official = game.villagers[0]
		official.visible = true
		official.move_mode = "routine"
		game._v07_home_action("exit",{})
		official.position = game.player.position
		life.state.data.known_people[str(official.data.uid)] = true
		check(life.career.accept(0).ok,"muhtar offers eligible imam role")
		var chosen: Dictionary = {}
		for meeting in life.state.data.meetings.values():
			if meeting.has("worship"):
				chosen = meeting
				break
		chosen.status = "finished"
		life.state.data.properties[chosen.venue].capacity = 6
		check(life.gatherings.slots(chosen).size()<=6,"worship respects venue capacity")
		chosen.worship_minutes = chosen.duration
		chosen.leader_present = true
		var before: int = game.coins
		life.worship.advance(life.state.now(),life.state.now())
		check(game.coins>before,"completed duty pays")
		before = game.coins
		life.worship.advance(life.state.now(),life.state.now())
		check(game.coins==before,"duty pays once")
		var validator = load("res://scripts/life/LifeState.gd").new()
		check(validator.restore(life.state.snapshot()).is_empty(),"career state validates")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("WorshipCareerTest PASS")
	quit(0 if failures.is_empty() else 1)
