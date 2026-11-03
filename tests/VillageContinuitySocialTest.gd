extends SceneTree
var failures: Array=[]
func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)
func _initialize(): call_deferred("run")
func run():
	var game=load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.voice_enabled=false
	var life=game.life
	life.set_process(false)
	game.minute=600
	game.inside_home=false
	var a=game.villagers[0]
	var b=game.villagers[1]
	game.player.position=Vector2(1100,1300)
	for person in [a,b]:
		person.set_process(false)
		person.position=game.player.position+Vector2(10,0)
		person.visible=true
		person.move_mode="market"
		person.data.follower=true
		person.data.age=30
		person.data.trust=80
		person.data.loyalty=80
		person.data.hostility=40
		person.data.life_hunger=0
		person.data.life_statuses={}
		person.data.community_role=""
		person.data.employment="unemployed"
		life.state.data.known_people[str(person.data.uid)]=true
	check(not life.member_offers.offer(a).is_empty(),"eligible member volunteers")
	check(life.member_offers.respond(a,true).ok,"voluntary duty can be accepted")
	check(a.data.community_role=="cook","offer uses actual community role")
	check(life.member_offers.offer(a).is_empty(),"assigned member does not keep proposing")
	life.continuity.data().last_scene=0
	life.village_scenes.tick()
	check(not life.village_scenes.data().is_empty(),"nearby hostile market conversation starts")
	var before=int(a.data.hostility)
	check(life.village_scenes.resolve().ok,"both sides can be heard physically")
	check(a.data.hostility==before-3,"mediation affects real hostility")
	check(not life.village_scenes.resolve().ok,"scene reward cannot repeat")
	life.visit_reputation.record(a.data,"meal")
	life.visit_reputation.share(a,b)
	var memories=b.data.community_memories.size()
	life.visit_reputation.share(a,b)
	check(b.data.community_memories.size()==memories,"same firsthand rumor deduplicated")
	check(not life.visit_reputation.data().has(str(b.data.uid)),"hearsay does not become firsthand testimony")
	a.position=game.player.position
	a.data.escort_mode="follow"
	a.data.escort_region=life.state.data.region_id
	a.data.life_hunger=0
	life.road_party.begin()
	life.journey.data().active=true
	check(str(a.data.uid) in life.road_party.data(),"nearby willing escort joins road")
	check(not a.visible and life.operations.reserved(str(a.data.uid)),"road actor cannot also work in village")
	life.escort.tick()
	check(a.data.get("escort_mode")=="follow","ordinary escort tick does not release road member")
	var saved=life.state.snapshot()
	check(life.state.restore(saved).is_empty(),"party and offers save correctly")
	life.road_party.arrive("sile")
	life.journey.data().active=false
	check(life.road_party.data().is_empty() and life.road_party.reserved(str(a.data.uid)),"escort begins timed return instead of duplicating resident")
	life.road_party.advance(life.state.now()+500)
	check(not life.road_party.reserved(str(a.data.uid)),"return completes")
	check(not life.operations.profile(str(a.data.uid)).has("escort_mode"),"finished return releases escort")
	game.queue_free()
	await process_frame
	if failures.is_empty(): print("PASS: VillageContinuitySocialTest"); quit(0)
	else: print("FAIL: ",failures); quit(1)
