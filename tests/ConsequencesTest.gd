extends SceneTree
var failures:Array[String]=[]
func _initialize() -> void: call_deferred("run")
func check(value:bool,message:String) -> void:
	if not value: failures.append(message)
func run() -> void:
	var game=load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	await physics_frame
	game.set_process(false); game.life.set_process(false); game.player.set_physics_process(false)
	for item in game.villagers: item.set_process(false)
	var service=preload("res://scripts/life/Consequences.gd").new()
	service.setup(game.life)
	var person=game.villagers[1]
	var uid:String=str(person.data.uid)
	person.position=Vector2(1260,900); game.player.position=Vector2(1250,900)
	person.visible=true; person.move_mode="routine"; person.data.inside=false
	game.life.state.data.known_people[uid]=true
	check(service.errors.is_empty(),"authored content valid")
	check(not service.observe("doctrine_exception",uid,"no-witness",{"rule_kind":"curfew","reason":"Gece görevi"}),"no omniscient witness")
	check(service.observe("doctrine_exception",uid,"exception-1",{"rule_kind":"curfew","reason":"Gece görevi","witnesses":[uid]}),"actual witness creates delayed case")
	check(not service.observe("aid",uid,"exception-1"),"receipt idempotency")
	var entry:Dictionary=service.data().cases.case_1
	service.advance(float(entry.due)-1)
	check(entry.status=="waiting","not early")
	service.advance(float(entry.due)+100000)
	check(entry.status=="open","large time skip opens exactly once")
	game.coins=0
	check(not service.choose("case_1","repair").ok and entry.status=="open","unaffordable choice unchanged")
	game.coins=20
	var money:int=person.data.money
	check(service.choose("case_1","repair").ok,"choose affordable branch")
	check(game.coins==18 and person.data.money==money+2,"actual transfer")
	check(not service.choose("case_1","repair").ok and game.coins==18,"cannot pay twice")
	var saved=JSON.parse_string(JSON.stringify(service.data()))
	check(preload("res://scripts/life/ConsequencesSchema.gd").valid(saved),"save schema roundtrip")
	game.life.powers.data().consequences=saved
	var trust:int=person.data.trust
	service.advance(float(saved.cases.case_1.due)+100000)
	check(person.data.trust==mini(100,trust+3),"later branch after restored time skip")
	trust=person.data.trust
	service.advance(float(saved.cases.case_1.due)+200000)
	check(person.data.trust==trust and game.coins==18,"no repeated consequence after load")
	check(service.observe("aid",uid,"aid-1"),"aid starts third authored chain")
	check(service.observe("sermon",uid,"sermon-1",{"heard":true,"title":"Dinlenen vaaz"}),"actual listener interpretation")
	check(not service.observe("sermon",uid,"sermon-2"),"non listener rejected")
	service.advance(float(service.data().cases.case_3.due))
	check(service.choose("case_3","stand").ok,"decline interpretation repair")
	trust=person.data.trust
	service.advance(float(service.data().cases.case_3.due))
	check(person.data.trust==maxi(0,trust-3),"unrepaired interpretation later costs trust")
	var invalid:Dictionary=saved.duplicate(true)
	invalid.cases.case_1.due=-4
	check(not preload("res://scripts/life/ConsequencesSchema.gd").valid(invalid),"malformed due rejected")
	game.free()
	for failure in failures: push_error(failure)
	print("CONSEQUENCES: %d failures" % failures.size())
	quit(1 if not failures.is_empty() else 0)
