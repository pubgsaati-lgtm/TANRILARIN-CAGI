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
	game.voice_enabled = false
	game._v07_install_home()
	game._v07_enter_home()
	var life = game.life
	var participant = game.villagers[1]
	participant.data.follower = true
	participant.data.trust = 90
	participant.data.life_statuses.clear()
	participant.position = game.home_pos+Vector2(200,0)
	var scheduled: Dictionary = life.gatherings.schedule("21:00",1,"zikir",life.home_id,true)
	check(scheduled.ok,"meeting scheduled")
	life.gatherings.announce(scheduled.id,[1])
	var meeting: Dictionary = life.state.data.meetings[scheduled.id]
	life.gatherings.advance(float(meeting.starts_at))
	check(participant.move_mode == "life_gathering" and meeting.attendee_ids.is_empty(),"walking before admission")
	participant.position = Vector2(game.home_pos.x,game.home_pos.y+30)
	life.gatherings.advance(float(meeting.starts_at)+1)
	check(meeting.attendee_ids == [1] and not participant.visible,"entered venue")
	check(life.gatherings.guests().size() == 1,"interior guests exposed")
	participant.visible = true
	life.gatherings.advance(float(meeting.starts_at)+2)
	check(not participant.visible,"restored attendee not duplicated outdoors")
	var trust: int = participant.data.trust
	life.gatherings.advance(float(meeting.starts_at)+121)
	check(participant.visible and participant.data.trust == trust+2,"release and memory reward")
	life.gatherings.advance(float(meeting.starts_at)+122)
	check(participant.data.trust == trust+2 and life.state.data.meetings.size() == 2,"repeat without duplicate reward")
	game.coins = 100
	life.community.install("microphone")
	life.community.install("speaker")
	game.minute = 23*60
	participant.position = game.home_pos
	check(life.gatherings.broadcast("Bu gece sohbet ediyoruz.","speaker",90).ok,"loud night broadcast")
	check(not life.community.data().complaints.is_empty(),"noise complaint")
	check(life.community.respond(0,"lower").ok,"volume response")
	check(life.voice.level == 25,"response changes real audio gain")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("GatheringsTest PASS")
	quit(0 if failures.is_empty() else 1)
