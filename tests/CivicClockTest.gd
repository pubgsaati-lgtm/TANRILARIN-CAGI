extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(value: bool, message: String) -> void:
	if not value: failures.append(message)
func scenario(sleeping: bool) -> Dictionary:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.coins = 500
	game._v07_action("home_buy",{})
	game._v07_enter_home()
	var life = game.life
	life.state.data.meetings.clear()
	life.worship.data().venues.clear()
	life.worship.data().planned.clear()
	check(life.worship.enable(life.home_id).ok,"isolated home worship schedule enabled")
	life.career.data().contract = {"region":life.state.data.region_id,"venue":life.home_id,"accepted":life.state.now(),"missed":0,"paid":0}
	var starts := INF
	for meeting in life.state.data.meetings.values():
		if meeting.region==life.state.data.region_id: starts = minf(starts,float(meeting.starts_at))
	game._advance_time(starts-life.state.now())
	game.v07_home.actor_position = life.worship.leader_position(life.home_id,life.state.data.region_id)
	check(life.worship.take_position().ok,"imam explicitly takes designated position")
	if sleeping: life.sleeping.hours(1,false)
	else: game._advance_time(60)
	var result: Dictionary = life.career.data().contract.duplicate(true)
	var before: int = game.coins
	life.worship.advance(life.state.now(),life.state.now())
	check(game.coins==before,"same clock cannot pay again")
	var snapshot: Dictionary = life.state.snapshot()
	snapshot.living.career.contract.paid = "broken"
	var validator = load("res://scripts/life/LifeState.gd").new()
	check(not validator.restore(snapshot).is_empty(),"broken civic state rejected")
	game.free()
	return result
func run() -> void:
	var awake: Dictionary = await scenario(false)
	var asleep: Dictionary = await scenario(true)
	check(int(awake.paid)>0,"present awake imam paid through real clock")
	check(int(asleep.paid)==0 and int(asleep.missed)>0,"sleep cannot farm duties")
	for message in failures: push_error(message)
	if failures.is_empty(): print("CivicClockTest PASS")
	quit(0 if failures.is_empty() else 1)
