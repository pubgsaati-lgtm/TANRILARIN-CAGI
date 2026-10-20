extends SceneTree
var failures:Array[String]=[]
func _initialize() -> void: call_deferred("run")
func check(value:bool,message:String) -> void:
	if not value: failures.append(message)
func run() -> void:
	var game=load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false); game.life.set_process(false)
	for npc in game.villagers: npc.set_process(false)
	var person=game.villagers[0]
	game.minute=600; game.weather="Açık"
	person.data.life_statuses={}
	game.life.requests.add_status(person.data,"illness",100,-1)
	person.data.work_units=0; person.data.erase("effective_work"); person.data.condition_work_credit=0.0
	person.data.follower=true; person.data.task="Odun topla"; person.data.job="Oduncu"
	person.visible=true; person.data.inside=false; person.move_mode="work"; person.position=person.destination
	var wood:int=game.wood
	for tick in range(10): game._on_villager_worked(person)
	check(person.data.work_units==10,"illness does not erase work attendance")
	check(absf(float(person.data.effective_work)-4.0)<0.001,"live effective production at forty percent")
	check(game.wood==wood+8,"physical wood output scaled with retained fractional credit")
	person.data.work_units=0; person.data.effective_work=0.0
	person.data.inside=true; person.move_mode="inside"
	for tick in range(10): game._hourly_simulation(10,true)
	check(person.data.work_units==10 and absf(float(person.data.effective_work)-4.0)<0.001,"time skip uses same status-adjusted work")
	person.data.money=200; person.data.income=100
	game._daily_economy()
	check(person.data.money==234,"wage comes from effective work minus upkeep")
	check(person.data.work_units==0 and person.data.effective_work==0.0,"daily work resets both ledgers")
	person.data.life_statuses.clear()
	game._hourly_simulation(10,true)
	check(person.data.work_units==1 and person.data.effective_work==1.0,"healed worker receives full production")
	game.cult_created=true
	var d=game.life.doctrine
	d.rule("Birinci kural","custom",true)
	var invalid:Dictionary=d.data().duplicate(true); invalid.serial=0
	check(not preload("res://scripts/life/DoctrineSchema.gd").valid(invalid),"save serial cannot overwrite existing rule")
	d.data().serial=0
	check(d.rule("İkinci kural","custom",true).ok,"allocator handles colliding runtime serial")
	check(d.data().rules.rule_1.title=="Birinci kural" and d.data().rules.size()==2,"existing rule not overwritten")
	game.life.open("doctrine")
	for button in game.life.panel.categories.get_children(): check(button.focus_mode==Control.FOCUS_ALL,"category keyboard focus")
	game.free()
	for failure in failures: push_error(failure)
	print("STATUS WORK: %d failures" % failures.size())
	quit(0 if failures.is_empty() else 1)
