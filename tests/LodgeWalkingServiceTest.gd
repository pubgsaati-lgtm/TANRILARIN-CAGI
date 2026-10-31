extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game=load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.voice_enabled=false
	if not load("res://tools/ConversationPlaytest.gd").prepare(game): game.free(); quit(1); return
	var life=game.life
	var home=game.v07_home
	home.set_process(false)
	life.state.data.properties[life.home_id].building_kind="dergah"
	life.conversation_panel.hide()
	for person in game.villagers: person.data.life_thirst=60; person.data.drink_preference="tea"
	life.lodge.room().fuel=2
	game.omens.rules.set_amount("food.water",20)
	game.omens.rules.set_amount("core.herb",20)
	var outcome: Dictionary=life.lodge.assign_job(0,"tea")
	if not outcome.ok: push_error(outcome.reason); game.free(); quit(1); return
	print("Initial job ",life.lodge.room().job)
	var start: Vector2=home.guest_positions["0"]
	var moved=false
	var frames=0
	while not life.lodge.room().job.is_empty() and frames<12000:
		home._process(0.1)
		life.lodge.tick(0.1)
		moved=moved or start.distance_to(home.guest_positions.get("0",start))>20
		frames+=1
		if frames%200==0: await process_frame
		if frames%300==0: print("Walk frame ",frames," stage ",life.lodge.room().job.get("stage",-1)," at ",home.guest_positions.get("0")," target ",Vector2(life.lodge.room().job.get("x",0),life.lodge.room().job.get("y",0)))
	var served: int=life.lodge.room().served.size()
	print("Walked service: frames=",frames," served=",served," cups=",life.lodge.room().cups.size()," moved=",moved)
	var ok=moved and served==9 and life.lodge.room().cups.is_empty() and life.lodge.room().job.is_empty()
	if not ok: push_error("Physical service did not complete for all nine guests: "+str(life.lodge.room().job))
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		get_root().get_texture().get_image().save_png("user://lodge-service.png")
	game.free()
	if ok: print("LodgeWalkingServiceTest PASS")
	quit(0 if ok else 1)
