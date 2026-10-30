extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game=load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.voice_enabled=false
	assert(load("res://tools/ConversationPlaytest.gd").prepare(game,"karakuyu.toolkit_ready_dergah_1",6))
	assert(game.v07_home.guest_frame.size()==6)
	assert(game.life.lodge.workers().size()==6)
	var late: Array=game.v07_home.seats.assign([{"id":9,"x":640,"y":400,"can_sit":true,"prefer_standing":true}])
	assert(late[0].get("standing",false),"late arrival prefers rear standing slot")
	game.life.state.data.properties[game.life.home_id].building_kind="dergah"
	game.wood=2
	# The user's fireplace image is decorative until explicitly assigned behavior.
	for item in game.v07_home.furniture:
		if "tas_somine" in str(item.get("asset","")): item.behavior="fireplace"
	var fuel: Dictionary=game.life.lodge.assign_job(0,"fuel")
	if not fuel.ok: push_error(fuel.reason); game.free(); quit(1); return
	var job: Dictionary=game.life.lodge.room().job
	game.v07_home.guest_positions["0"]=Vector2(job.x,job.y)
	game.life.lodge.tick(21)
	assert(game.wood==1 and game.life.lodge.room().fuel==3,"fuel task consumes one wood exactly")
	game.life.lodge.tick(21)
	assert(game.wood==1,"completed task cannot consume again")
	var before: int=game.coins
	var controls=load("res://tools/LodgeTestControls.gd").new()
	controls.game=game
	game.add_child(controls)
	assert(not controls.is_processing(),"Test controls must not run against a normal user path")
	assert(game.coins==before)
	assert(not preload("res://scripts/life/TestTargetOverlay.gd").enabled)
	game.free()
	print("LodgeFixtureTest PASS")
	quit()
