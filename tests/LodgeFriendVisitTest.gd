extends SceneTree
var failures: Array[String]=[]
func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game=load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false); game.life.set_process(false); game.voice_enabled=false
	game.coins=200
	game._v07_action("home_buy",{})
	game._v07_enter_home()
	var life=game.life
	game.minute=600
	life.quick.hide(); life.panel.hide()
	var host=game.villagers[1]
	var friend=game.villagers[2]
	for person in [host,friend]:
		person.data.inside=false; person.data.erase("gathering_venue"); person.data.dead=false
		person.move_mode="routine"; person.visible=true
	host.data.trust=80
	host.data.bonds={str(friend.data.uid):{"affinity":50,"day":int(game.day),"kind":"friend"}}
	life.state.data.known_people[str(host.data.uid)]=true
	life.state.data.known_people.erase(str(friend.data.uid))
	var record={"host":str(host.data.uid),"friend":str(friend.data.uid),"venue":life.home_id,"region":life.state.data.region_id,"due":life.state.now(),"retry":0.0}
	life.lodge.habits.data().referrals.append(record)
	life.home_visitors.tick()
	check(life.home_visitors.pending.get("companion","")==str(friend.data.uid),"friend travels with host")
	check(friend.move_mode=="life_home_visit" and life.home_visitors.reserved(friend.data),"companion physically reserved")
	var property: Dictionary=life.state.data.properties[life.home_id]
	host.position=Vector2(property.x,property.y)
	friend.position=host.position+Vector2(28,0)
	life.home_visitors.tick()
	life.quick.hide()
	var invitation: Dictionary=life.home_visitors.invite()
	check(invitation.ok,"both guests invited: "+str(invitation.reason))
	check(not friend.visible and friend.data.get("gathering_venue","")==life.home_id,"friend enters actual meeting")
	check(not life.state.data.known_people.get(str(friend.data.uid),false),"friend not automatically acquainted")
	check(life.lodge.habits.data().referrals.is_empty(),"successful referral consumed")
	check(life.state.restore(life.state.snapshot()).is_empty(),"visit save restores")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("LodgeFriendVisitTest PASS")
	quit(0 if failures.is_empty() else 1)
