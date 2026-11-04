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
	var scheduled: Dictionary = life.gatherings.schedule("21:00",1,"sohbet",life.home_id,true)
	check(scheduled.ok,"meeting scheduled")
	life.gatherings.announce(scheduled.id,[1])
	var meeting: Dictionary = life.state.data.meetings[scheduled.id]
	life.gatherings.advance(float(meeting.starts_at))
	check(participant.move_mode == "life_gathering" and meeting.attendee_ids.is_empty(),"walking before admission")
	participant.position = Vector2(game.home_pos.x,game.home_pos.y+30)
	life.gatherings.advance(float(meeting.starts_at)+1)
	check(meeting.attendee_ids == [1] and not participant.visible,"entered venue")
	check(life.gatherings.guests().size() == 1,"interior guests exposed")
	life.calls.queue.append({"id":1,"need":"health","expires":float(meeting.starts_at)+120})
	var called: Dictionary = life.gatherings.guests()[0]
	check(not called.seated and not called.get("can_sit",true),"help queue overrides furniture reservation")
	life.calls.queue.clear()
	var room = game.v07_home
	var physical_slots: Array = life.gatherings.slots(meeting)
	check(physical_slots.any(func(slot): return slot.has("seat_id")),"capacity includes physical furniture seats")
	for slot in physical_slots:
		check(not room.guest_route(room.ENTRY,Vector2(slot.x,slot.y)).is_empty(),"all admitted positions reachable")
	participant.visible = true
	life.gatherings.advance(float(meeting.starts_at)+2)
	check(not participant.visible,"restored attendee not duplicated outdoors")
	var trust: int = participant.data.trust
	life.gatherings.advance(float(meeting.starts_at)+121)
	check(participant.visible and participant.data.trust == trust+2,"release and memory reward")
	life.gatherings.advance(float(meeting.starts_at)+122)
	var custom_meetings: Array = life.state.data.meetings.values().filter(func(entry): return not entry.has("worship"))
	check(participant.data.trust == trust+2 and custom_meetings.size() == 2,"repeat without duplicate reward")
	var repeated: Array = custom_meetings.filter(func(entry): return entry.status=="scheduled" and entry.get("repeat",false) and entry.venue==meeting.venue)
	check(repeated.size()==1 and float(repeated[0].starts_at)==float(meeting.starts_at)+1440 and repeated[0].notified_ids==meeting.notified_ids,"exactly one next-day repeat preserves invitees")
	game.coins = 100
	life.community.install("microphone")
	life.community.install("speaker")
	game.minute = 23*60
	participant.position = game.home_pos
	var previous_position: Vector2 = room.actor_position
	var previous_seated: bool = room.seated
	check(life.gatherings.broadcast("Bu gece sohbet ediyoruz.","speaker",90).ok,"loud night broadcast")
	check(room.actor_position==previous_position and room.seated==previous_seated,"broadcast preserves actual posture and position")
	check(not life.community.data().complaints.is_empty(),"noise complaint")
	check(life.community.respond(0,"lower").ok,"volume response")
	check(life.voice.level == 25,"response changes real audio gain")
	life.messages.cancel(str(life.community.data().broadcast.meeting))
	life.community.data().broadcast.clear()
	room.seats.assign([])
	check(room.seats.claim_player(1),"player reserves real sofa before broadcast")
	room.seated = true
	room.actor_position = room._item_rect(room.furniture[1]).get_center()
	var occupied_position: Vector2 = room.actor_position
	var occupied_seat: String = room.seats.player_seat
	check(life.gatherings.broadcast("Oturarak sohbet ediyoruz.","normal",40).ok,"seated broadcast")
	check(room.seated and room.actor_position==occupied_position and room.seats.player_seat==occupied_seat,"broadcast retains reserved furniture")
	check(not life.gatherings.schedule("22:00",2,"sohbet",life.home_id,false).ok,"repeating meeting reserves its time")
	var absent: Dictionary = life.gatherings.schedule("18:00",3,"sohbet",life.home_id,false)
	var absent_meeting: Dictionary = life.state.data.meetings[absent.id]
	absent_meeting.notified_ids = [1]
	participant.position = game.home_pos
	life.gatherings.advance(float(absent_meeting.starts_at))
	var before_absence: int = participant.data.trust
	game.inside_home = false
	life.gatherings.advance(float(absent_meeting.starts_at)+121)
	check(participant.data.trust<before_absence,"brief visit does not earn full meeting reward")
	var restored = load("res://scripts/life/LifeState.gd").new()
	check(restored.restore(life.state.snapshot()).is_empty(),"presence tracking survives validated save")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("GatheringsTest PASS")
	quit(0 if failures.is_empty() else 1)
