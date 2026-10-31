extends SceneTree
var failures: Array[String]=[]
func check(ok: bool, text: String) -> void:
	if not ok: failures.append(text)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game=load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false); game.voice_enabled=false
	check(load("res://tools/ConversationPlaytest.gd").prepare(game),"fixture opens")
	var life=game.life
	var h=life.lodge.habits
	var home=game.v07_home
	home.set_process(false)
	life.state.data.properties[life.home_id].building_kind="dergah"
	var person=game.villagers[1]
	var friend=game.villagers[2]
	person.data.trust=80
	person.data.bonds={str(friend.data.uid):{"affinity":50,"day":int(game.day),"kind":"friend"}}
	h.arrived(1); h.arrived(1)
	check(h.regular(person.data).visits==1,"arrival once per day")
	h.remember_seat(1,"seat_a")
	game.day+=1
	h.arrived(1)
	check(h.regular(person.data).visits==2,"return becomes regular")
	var slots={"seat_a":{"x":500,"y":400},"seat_b":{"x":510,"y":400}}
	check(h.score(person.data,"seat_a",slots,{})<h.score(person.data,"seat_b",slots,{}),"preferred seat retained")
	h.response(1,2,"Birbirimize yardım edelim.")
	h.leaving(1); h.leaving(1)
	check(h.data().referrals.size()==1,"one invitation for actual friend")
	check(float(h.data().referrals[0].due)>life.state.now(),"friend cannot arrive same moment")
	var snapshot=life.state.snapshot()
	check(life.state.restore(snapshot).is_empty(),"new social state round-trips")
	check(h.data().referrals.size()==1 and h.regular(person.data).seat=="seat_a","invitation and seat persist")
	home.guest_positions={"1":Vector2(500,400)}
	h.confidence(1,"Özel söz")
	check(h.data().confidence.is_empty(),"no witness means no rumor")
	home.guest_positions["2"]=Vector2(540,400)
	h.confidence(1,"Özel söz")
	check(h.data().confidence.size()==1 and h.data().confidence[0].witnesses==[str(friend.data.uid)],"only physically close witness")
	var listener=game.villagers[3]
	game.inside_home=false
	friend.visible=true; listener.visible=true
	friend.data.doubt=65
	friend.position=Vector2(400,400); listener.position=Vector2(440,400)
	h.share(friend,listener); h.share(friend,listener)
	check(h.data().confidence[0].heard.size()==1,"witness tells a nearby listener only once")
	game.inside_home=true
	life.conversation.speech_seconds=0
	life.conversation.social.reset()
	life.conversation.data().pending={}
	life.conversation.data().topic="mercy"
	person.data.anger=0; person.data.doubt=10
	h.response(1,-1,"Sorunu geçiştirdim.")
	check(not h.followup(person).is_empty(),"skeptical visitor gets answerable followup")
	person.data.anger=80
	h.response(1,-2,"Sorgulama.")
	h.tick(9)
	check(1 in life.conversation.data().left,"angry visitor actually leaves")
	var invalid=life.state.snapshot()
	invalid.community.lodge_habits.referrals[0].due=-1
	check(not life.state.restore(invalid).is_empty(),"bad social save rejected")
	game.free()
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("LodgeHabitsIntegrationTest PASS")
	quit(0 if failures.is_empty() else 1)
