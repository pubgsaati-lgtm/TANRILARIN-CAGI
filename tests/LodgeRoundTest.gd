extends SceneTree
var failures: Array[String]=[]
func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game=load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.voice_enabled=false
	game.coins=200
	game._v07_action("home_buy",{})
	game._v07_enter_home()
	var life=game.life
	life.state.data.properties[life.home_id].building_kind="dergah"
	game.v07_home.set_process(false)
	game.v07_home.actor_position=Vector2(640,420)
	life.conversation.start()
	game.v07_home.guest_frame=[]
	for id in range(10):
		var person=game.villagers[id]
		person.data.follower=true
		person.data.trust=80
		person.data.interest=80
		person.data.life_thirst=60; person.data.drink_preference="tea"
		person.data.life_hunger=0
		person.data.money=100
		person.data.life_statuses={}
		game.v07_home.guest_frame.append({"id":id,"x":640.0+id*4,"y":400.0,"can_sit":true})
		game.v07_home.guest_positions[str(id)]=Vector2(640+id*4,400)
	life.lodge.room().fuel=2
	game.omens.rules.set_amount("food.water",20)
	game.omens.rules.set_amount("core.herb",20)
	check(life.lodge.assign_job(0,"tea").ok,"tea job starts")
	check(game.villagers[1].data.life_thirst==60,"assignment is not instant service")
	var steps=0
	var served_before_save=false
	while not life.lodge.room().job.is_empty() and steps<100:
		var job: Dictionary=life.lodge.room().job
		game.v07_home.guest_positions["0"]=Vector2(job.x,job.y)
		life.lodge.tick(21.0)
		if not served_before_save and game.villagers[1].data.life_thirst<60:
			var uid=str(game.villagers[1].data.uid)
			check(float(life.lodge.room().cups[uid].drink_left)>0,"fresh tea remains for drinking")
			var collect={"type":"collect","uid":uid,"done":false}
			load("res://scripts/life/LodgeServiceRound.gd").visit(life.lodge,job,collect)
			check(not collect.done and life.lodge.room().cups.has(uid),"fresh cup cannot be collected")
			check(life.state.restore(life.state.snapshot()).is_empty(),"mid-service save restores")
			check(float(life.lodge.room().cups[uid].drink_left)>0,"drinking timer survives reload")
			served_before_save=true
		steps+=1
	check(steps<100 and served_before_save,"ten guest service and collection completes")
	check(game.villagers[1].data.life_thirst==30,"one portion only after reload")
	check(life.economy.count("food.water")==11,"nine guests consume nine water; worker excluded")
	check(life.lodge.room().fuel==1,"fuel consumed once")
	check(life.lodge.room().get("cups",{}).is_empty(),"all empty cups collected")
	# Legacy in-progress meal jobs remain valid and finish with their original semantics.
	game.villagers[1].data.life_hunger=60
	game.omens.rules.set_amount("food.bread",2)
	var legacy: Dictionary={"npc":0,"uid":str(game.villagers[0].data.uid),"kind":"bread","x":640.0,"y":400.0,"seconds":0.0,"travel":0.0}
	life.lodge.room().job=legacy
	game.v07_home.guest_positions["0"]=Vector2(640,400)
	life.lodge.tick(21)
	check(game.villagers[1].data.life_hunger==45 and life.economy.count("food.bread")==1,"legacy saved meal job completes safely")
	life.conversation.send("Bugün merhameti konuşalım.","normal",50)
	life.conversation.give_floor(1)
	check(not life.conversation.give_floor(2).ok,"one floor holder")
	life.conversation.finish_turn()
	check(life.conversation.data().pending.is_empty(),"speaker released")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("LodgeRoundTest PASS")
	quit(0 if failures.is_empty() else 1)
