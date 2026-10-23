extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(value: bool, caption: String) -> void:
	if not value: failures.append(caption)
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.coins = 500
	game.voice_enabled = false
	game._v07_install_home()
	game._v07_enter_home()
	var life = game.life
	life.knowledge.data().learned.append("spell.heal")
	life.state.data.known_people["karakuyu:0"] = true
	life.community.install("microphone")
	life.community.install("speaker")
	check(life.broadcast_network.install("street").ok,"speaker installed")
	check(not life.broadcast_network.install("street").ok,"duplicate speaker refused")
	var home: Dictionary = life.state.data.properties[life.home_id]
	var person = game.villagers[0]
	person.position = Vector2(home.x,home.y)+Vector2(0,100)
	person.data.inside = false
	check(life.broadcast_network.hears(person,home,"speaker",100),"amplified signal heard")
	check(not life.broadcast_network.hears(person,home,"normal",10),"quiet speech not village wide")
	check(not life.broadcast_network.hears(person,home,"speaker",0),"muted not heard")
	var scheduled: Dictionary = life.messages.schedule("karakuyu",life.state.now()+120)
	life.state.data.meetings[scheduled.id].merge({"custom":true,"venue":"square","kind":"vaaz","repeat":false,"decisions":{},"positions":{},"leader_present":false,"rewarded":false})
	life.gatherings.announce(scheduled.id,[0])
	var rescheduled_at: float = life.state.now()+180
	for attempt in range(96):
		if life.messages.availability("karakuyu",rescheduled_at,120,scheduled.id).ok: break
		rescheduled_at += 30
	check(life.broadcast_network.update_meeting(scheduled.id,life.home_id,rescheduled_at).ok,"reschedule")
	check(life.state.data.meetings[scheduled.id].notified_ids.is_empty(),"old notice invalidated")
	check(life.broadcast_network.weekdays(scheduled.id,[4]).ok,"weekly cadence")
	check(not life.broadcast_network.weekdays(scheduled.id,[]).ok,"empty cadence refused")
	person.position = Vector2(home.x,home.y)
	person.data.follower = true
	person.data.trust = 90
	life.requests.add_status(person.data,"illness",30,-1)
	check(life.gatherings.broadcast("Şifa isteyen gelsin","speaker",50).ok,"healing broadcast")
	life.gatherings.advance(life.state.now()+2)
	check(person.data.get("gathering_venue","")==life.home_id,"sick invitee admitted")
	game.v07_home._process(0.0)
	check(game.v07_home.guest_frame.any(func(guest): return int(guest.id)==int(person.data.id)),"admitted guest appears in physical interaction frame")
	game.v07_home.guest_positions[str(int(person.data.id))] = Vector2(640,280)
	game.v07_home.actor_position = Vector2(640,220)
	game.omens.rules.set_amount("core.herb",1)
	game.mana = 100
	check(life.effects.cast("spell.heal",{"npc":int(person.data.id)},true).ok,"indoor healing interaction")
	var validator = load("res://scripts/life/LifeState.gd").new()
	check(validator.restore(life.state.snapshot()).is_empty(),"network saves")
	game.free()
	for caption in failures: push_error(caption)
	if failures.is_empty(): print("BroadcastNetworkTest PASS")
	quit(0 if failures.is_empty() else 1)
