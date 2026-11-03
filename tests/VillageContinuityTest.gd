extends SceneTree
var failures: Array = []
func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)
func _initialize(): call_deferred("run")
func run():
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.voice_enabled=false
	var life=game.life
	check(life.get("garden")!=null,"garden service is connected")
	if life.get("garden")==null:
		print("FAIL: ",failures); quit(1); return
	var id="karakuyu.founder_home"
	var property=life.state.data.properties[id]
	property.owners=[-1]; property.built=true
	game.home_owned=true
	game.inside_home=false
	game.player.position=life.garden.position_for(id)
	game.omens.rules.set_amount("food.tomato",2)
	game.omens.rules.set_amount("food.water",4)
	check(life.garden.plant(id,"food.tomato").ok,"plant at owned home")
	check(not life.garden.plant(id,"food.tomato").ok,"occupied plot rejects duplicate planting")
	check(not life.garden.harvest(id).ok,"cannot harvest before growth")
	check(life.garden.water(id).ok,"water consumes real supply")
	var plot=life.garden.data()[id]
	var start=float(plot.last)
	var initial_progress=float(plot.progress)
	life.garden.advance(start+720)
	var batch=plot.duplicate(true)
	plot.progress=initial_progress; plot.last=start
	for minute in range(60,721,60): life.garden.advance(start+minute)
	check(is_equal_approx(float(plot.progress),float(batch.progress)),"partitioned garden time equals one jump")
	var progress=float(plot.progress)
	life.garden.advance(start+720)
	check(plot.progress==progress,"time replay does not grow twice")
	life.garden.advance(start+6000)
	check(plot.progress<=1440,"unwatered time cannot grow indefinitely")
	plot.progress=2880
	check(life.garden.harvest(id).ok,"mature harvest succeeds")
	check(not life.garden.harvest(id).ok,"harvest cannot duplicate")
	var person=game.villagers[0]
	life.visit_reputation.record(person.data,"meal")
	life.visit_reputation.record(person.data,"meal")
	check(life.visit_reputation.data()[str(person.data.uid)].meal==1,"same-day hospitality counted once")
	check(life.village_letters.enqueue(person.data,"İşler düzeldi.").ok,"letter queued")
	check(life.village_letters.delivered().is_empty(),"letter not instantly delivered")
	life.village_letters.advance(life.state.now()+181)
	check(life.village_letters.delivered().size()==1,"letter delivered after travel")
	var saved=life.state.snapshot()
	check(life.state.restore(saved).is_empty(),"new state survives save round trip")
	var bad=saved.duplicate(true)
	bad.living.village_continuity.gardens[id]={"crop":"food.tomato","progress":-1,"last":0,"water_until":0,"rate":1}
	check(not life.state.restore(bad).is_empty(),"malformed garden rejected")
	game.queue_free()
	await process_frame
	if failures.is_empty(): print("PASS: VillageContinuityTest"); quit(0)
	else: print("FAIL: ",failures); quit(1)
