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
	var life = game.life
	var worship = life.worship
	check(worship.data().venues.get("karakuyu","")=="karakuyu.native_legacy_6","fresh village uses actual native mosque")
	var legacy := "karakuyu.presentation_chapel"
	life.state.data.properties[legacy] = {"x":1000.0,"y":1000.0,"region":"karakuyu","built":true,"public_access":true,"visual_from_map":true,"owners":[],"building_kind":"mescit"}
	worship.data().venues.karakuyu = legacy
	life.career.data().contract = {"region":"karakuyu","venue":legacy}
	worship.ensure_public_schedule()
	check(worship.data().venues.karakuyu=="karakuyu.native_legacy_6","legacy automatic chapel repaired")
	check(life.career.data().contract.venue=="karakuyu.native_legacy_6","imam contract follows migrated venue")
	for meeting in life.state.data.meetings.values():
		if meeting.get("region","")=="karakuyu" and meeting.has("worship") and meeting.status=="scheduled": check(meeting.venue=="karakuyu.native_legacy_6","pending service uses correct entrance")
	worship.data().venues.karakuyu = legacy
	var active_meeting: Dictionary = {}
	for meeting in life.state.data.meetings.values():
		if meeting.get("region","")=="karakuyu" and meeting.has("worship") and meeting.status=="scheduled":
			active_meeting = meeting
			break
	active_meeting.status = "gathering"
	active_meeting.venue = legacy
	worship.ensure_public_schedule()
	check(worship.data().venues.karakuyu==legacy and active_meeting.venue==legacy,"active congregation not teleported by migration")
	active_meeting.status = "scheduled"
	worship.data().explicit_venues = {"karakuyu":true}
	worship.ensure_public_schedule()
	check(worship.data().venues.karakuyu==legacy,"explicit user venue preserved")
	var room = game.v07_home
	room.furniture.clear()
	room.seats.reset(room)
	var assigned: Array = room.seats.assign([{"id":0,"x":640.0,"y":420.0,"can_sit":false,"worship_seated":true,"facing":1}])
	check(assigned[0].facing==3,"prayer overrides sideways authored facing")
	var visual = preload("res://scripts/life/ActionVisual.gd")
	check(visual.prayer_posture(1).kneeling,"prayer starts kneeling")
	check(visual.prayer_posture(7).scale==Vector2.ONE,"prayer does not squash character")
	check(visual.prayer_posture(12).kneeling,"prayer has kneeling phase")
	game.queue_free()
	if failures.is_empty(): print("WorshipPresentationTest PASS")
	else:
		for failure in failures: push_error(failure)
	quit(0 if failures.is_empty() else 1)
