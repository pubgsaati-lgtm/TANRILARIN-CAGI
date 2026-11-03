extends SceneTree
var game
var failures:Array[String]=[]
func _initialize() -> void: call_deferred("run")
func check(value:bool,message:String) -> void:
	if not value: failures.append(message)
func run() -> void:
	game=load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	await physics_frame
	game.set_process(false); game.life.set_process(false); game.player.set_physics_process(false)
	for person in game.villagers: person.set_process(false)
	var d=game.life.doctrine
	check(not d.rule("Alkol yasak","alcohol",true).ok,"requires founded community")
	game.cult_created=true
	check(d.rule("Alkol yasak","alcohol",true).ok,"publish alcohol")
	check(d.rule("Gece dışarı çıkma","curfew",true,21,6).ok,"publish overnight curfew")
	check(not d.rule("Hatalı","curfew",true,6,6).ok,"reject ambiguous equal hours")
	check(not d.rule("Hatalı","curfew",true,24,6).ok,"reject invalid hours")
	check(d.rule("Toplantıda bağırma","custom",true).ok,"custom prohibition")
	game.minute=23*60
	check(d.active_rule("curfew","player")=="rule_2","overnight active late")
	game.minute=5*60
	check(d.active_rule("curfew","player")=="rule_2","overnight active early")
	game.minute=6*60
	check(d.active_rule("curfew","player").is_empty(),"end boundary exclusive")
	for person in game.villagers: person.visible=false
	check(not d.violation("alcohol"),"no witnesses no omniscient penalty")
	var person=game.villagers[1]
	person.position=Vector2(1260,900); game.player.position=Vector2(1250,900)
	person.visible=true; person.move_mode="routine"; person.data.inside=false
	game.life.state.data.known_people[str(person.data.uid)]=true
	var old_trust:int=person.data.trust
	check(d.violation("alcohol"),"nearby witness records violation")
	check(person.data.trust==maxi(0,old_trust-3),"leader inconsistency costs trust")
	check(not d.violation("alcohol"),"no repeated frame penalty")
	check(d.exception("rule_2",1,"Gece görevi").ok,"named reasoned exception")
	game.minute=23*60
	person.data.follower=true; person.data.loyalty=80
	check(not d.route(person),"exception exempts route")
	check(d.revoke_exception("rule_2",str(person.data.uid)).ok,"revoke exception")
	check(d.route(person),"loyal follower heads home")
	person.move_mode="routine"
	person.data.trust=70 # A willing delegate must trust the leader.
	check(d.assign(1,"steward").ok,"face to face delegate")
	var donor=game.villagers[2]
	donor.data.follower=true; donor.data.loyalty=80; donor.data.money=10
	var money:int=game.coins
	d.advance(game.life.state.now()+1440)
	check(game.coins==money+1 and donor.data.money==9,"real donor pays steward collection")
	d.advance(game.life.state.now()+1440)
	check(game.coins==money+1,"delegate reward once per day")
	d.after_sermon([person])
	check(d.answer(1,"honest").ok,"answer real listener question")
	check(not d.answer(1,"honest").ok,"cannot farm answer")
	game.books.append({"id":999,"title":"İlk Öğreti","pages":["Birbirimizi dinleyelim."],"copies":1,"readers":[],"created_day":game.day})
	check(d.archive_book(999).ok,"archive existing book")
	check(d.rule("Alkol yasak","alcohol",false,21,6,"rule_1").ok,"amend prohibition")
	check(not d.contradictions().is_empty(),"old written rule exposes inconsistency")
	var meeting={"region":"karakuyu","venue":"square","attendee_ids":[1,2],"leader_present":true}
	d.sacred(meeting,"test")
	var meaning:int=d.data().sites["karakuyu:square"].meaning
	d.sacred(meeting,"test")
	check(d.data().sites["karakuyu:square"].meaning==meaning,"sacred event once")
	check(not d.buy_wine(8).ok,"wine cannot be bought remotely")
	check(preload("res://scripts/life/DoctrineSchema.gd").valid(d.data()),"doctrine strict schema")
	var snapshot:Dictionary=game.life.state.snapshot()
	check(game.life.state.restore(snapshot).is_empty(),"roundtrip all new ledgers")
	var broken:Dictionary=snapshot.duplicate(true)
	broken.living.doctrine.rules.rule_2.start=99
	check(not game.life.state.restore(broken).is_empty(),"malformed hours rejected atomically")
	check(d.data().rules.rule_2.start==21,"live state preserved after invalid load")
	game.life.open("doctrine")
	for section in ["rules","people","books","sites","journal"]:
		game.life.panel.context.section=section
		game.life.panel.render()
		await process_frame
	game.life.close()
	game.free()
	for failure in failures: push_error(failure)
	print("DOCTRINE: %d failures" % failures.size())
	quit(1 if not failures.is_empty() else 0)
