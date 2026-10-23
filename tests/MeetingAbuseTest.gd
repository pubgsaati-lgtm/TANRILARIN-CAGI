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
	var starts: float = life.state.now()+240
	while not life.messages.availability("karakuyu",starts).ok: starts += 30
	var first: Dictionary = life.messages.schedule("karakuyu",starts)
	check(first.ok,"first meeting allowed")
	var accepted := 0
	for attempt in range(50):
		if life.messages.schedule("karakuyu",starts).ok: accepted += 1
	check(accepted==0,"50 duplicate clicks cannot create meetings")
	check(not life.messages.schedule("sile",starts+30).ok,"cannot lead overlapping meetings in different villages")
	var before: int = game.coins
	var soon: Dictionary = life.messages.schedule("karakuyu",life.state.now()+30)
	check(soon.ok,"short notice meeting may be announced locally")
	if soon.ok:
		check(not life.messages.send(soon.id).ok,"messenger cannot arrive after start")
		check(game.coins==before,"late messenger rejection costs nothing")
	life.state.data.meetings.clear()
	starts = (floorf(life.state.now()/1440)+1)*1440+480
	for index in range(3): check(life.messages.schedule("karakuyu",starts+index*180).ok,"daily slot allowed")
	check(not life.messages.schedule("karakuyu",starts+540).ok,"daily player meeting limit")
	var identifiers: Array = life.state.data.meetings.keys()
	var planned: Dictionary = life.state.data.meetings[identifiers[1]]
	planned.merge({"custom":true,"venue":"square","kind":"sohbet","decisions":{},"positions":{},"repeat":false,"leader_present":false,"rewarded":false})
	var original_start: float = planned.starts_at
	check(not life.broadcast_network.update_meeting(identifiers[1],"square",starts).ok,"reschedule cannot bypass conflict guard")
	check(planned.starts_at==original_start,"failed reschedule preserves original")
	check(life.gatherings.announce(identifiers[1],[0]).ok,"first announcement")
	check(not life.gatherings.announce(identifiers[1],[0]).ok,"same listeners cannot be announced twice")
	check(life.messages.cancel(identifiers[0]).ok,"old plan may be cancelled")
	check(life.messages.schedule("karakuyu",starts).ok,"cancel frees the slot")
	var restored = load("res://scripts/life/LifeState.gd").new()
	check(restored.restore(life.state.snapshot()).is_empty(),"calendar state remains save compatible")
	check(life.messages.cancel_pending().ok,"legacy excess plans can be cleared explicitly")
	check(life.state.data.meetings.values().all(func(meeting): return meeting.status=="finished"),"bulk cancellation stops all personal pending plans")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("MeetingAbuseTest PASS")
	quit(0 if failures.is_empty() else 1)
