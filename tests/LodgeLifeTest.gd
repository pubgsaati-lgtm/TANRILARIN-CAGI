extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(value: bool, text: String) -> void:
	if not value: failures.append(text)
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.voice_enabled=false
	var life = game.life
	if life.get("lodge")==null:
		push_error("Lodge service missing"); game.free(); quit(1); return
	game.coins=200
	game._v07_action("home_buy",{})
	game._v07_enter_home()
	var property: Dictionary = life.state.data.properties[life.home_id]
	property.building_kind="dergah"
	check(is_equal_approx(life.lodge.time_scale(),0.05),"lodge clock 20 times slower")
	game.inside_home=false
	check(life.lodge.time_scale()==1.0,"outside time unchanged")
	game.inside_home=true
	var chat = life.conversation
	chat.data().last_spoke=0
	chat.start()
	check(chat.data().last_spoke==life.state.now(),"new conversation resets silence")
	game.v07_home.guest_frame=[{"id":0,"x":640,"y":400,"can_sit":true}]
	game.v07_home.guest_positions={"0":Vector2(640,400)}
	game.v07_home.actor_position=Vector2(640,420)
	var person = game.villagers[0]
	person.data.follower=true
	person.data.trust=85
	person.data.life_hunger=60
	life.state.data.known_people[str(person.data.uid)]=true
	chat.send("Aç olanları dinliyorum.","normal",50)
	chat.set_topic("food")
	chat.give_floor(0)
	chat.data().last_spoke=0
	chat.answer(0)
	check(chat.data().last_spoke==life.state.now(),"answer resets silence")
	check(life.lodge.private_candidates()==[0],"real need qualifies for private talk")
	person.data.life_statuses={}
	person.data.life_hunger=0
	person.data.money=100
	check(life.lodge.private_candidates().is_empty(),"no invented need")
	person.data.life_hunger=60
	game.omens.rules.set_amount("food.bread",0)
	check(not life.lodge.serve("bread").ok,"no free food")
	game.omens.rules.set_amount("food.bread",2)
	check(life.lodge.serve("bread").ok,"real food served")
	check(life.economy.count("food.bread")==1 and person.data.life_hunger==45,"one portion consumed")
	check(not life.lodge.serve("bread").ok,"repeat serving capped per session")
	check(not life.conversation_care.recall(person.data).is_empty(),"direct help remembered")
	life.lodge.room().dirt=40.0
	check(life.lodge.assign_job(0,"clean").ok,"present disciple can clean")
	check(not life.lodge.assign_job(0,"clean").ok,"duplicate job blocked")
	var job: Dictionary = life.lodge.room().job
	game.v07_home.guest_positions["0"]=Vector2(job.x,job.y)
	life.lodge.tick(21)
	check(life.lodge.room().job.is_empty() and life.lodge.room().dirt==0,"physical task completes once")
	check(life.state.restore(life.state.snapshot()).is_empty(),"lodge save roundtrip")
	var corrupted: Dictionary=life.state.snapshot()
	corrupted.community.lodge_rooms[life.home_id].fuel=-1
	check(not life.state.restore(corrupted).is_empty(),"invalid lodge save rejected without mutation")
	check(life.lodge.room().fuel==0,"bad restore preserves state")
	chat.data().last_spoke=life.state.now()
	var meeting: Dictionary=life.state.data.meetings[life.community.data().broadcast.meeting]
	life.gatherings.advance(life.state.now()+180)
	check(meeting.status!="finished","active conversation extends meeting deadline before expiry")
	person.data.life_hunger=60
	life.lodge.offer_private()
	check(life.lodge.accept_private(0).ok,"real private request accepted")
	check(life.lodge.private_id==0 and chat.audience()==[0],"private audience excludes others")
	check(chat.data().pending.get("npc",-1)==0,"private need generates appropriate question")
	check(not chat.send("Özel konuşalım.","megaphone",50).ok,"private talk never broadcasts")
	check(chat.send("Seni dinliyorum.","normal",50).ok,"private normal speech works")
	check(life.state.restore(life.state.snapshot()).is_empty() and life.lodge.private_id==0,"private conversation save roundtrip")
	chat.end()
	check(life.lodge.private_id==-1 and not chat.departure_guests().is_empty(),"private guest walks out on end")
	game.v07_home.guest_positions["0"]=game.v07_home.ENTRY
	chat.tick(0.1)
	check(chat.departure_guests().is_empty() and person.visible and not person.data.has("gathering_venue"),"finished chat releases person at real door")
	game.speed_multiplier=1
	game.v08_panel.hide()
	game.v07_hub.hide()
	life.close()
	var before_time: float=life.state.now()
	game._process(20.0)
	check(absf(life.state.now()-before_time-1.0)<0.01,"real game clock advances one minute in twenty lodge seconds")
	game.free()
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("LodgeLifeTest PASS")
	quit(0 if failures.is_empty() else 1)
