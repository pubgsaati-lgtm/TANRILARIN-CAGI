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
	var initial: Dictionary=game.life.lodge.room().job
	var at=Vector2(initial.x,initial.y)
	game.life.lodge.cancel_job()
	var furniture: Dictionary=game.v07_home.furniture[0]
	var object_id=str(furniture.get("studio_id",furniture.get("id","")))
	var runtime=load("res://scripts/visual/ActionStudioRuntime.gd")
	var points: Array=[]
	for kind in ["pickup","fuel","return","interact"]:
		points.append({"id":kind,"object":object_id,"kind":kind,"x":at.x-float(furniture.x),"y":at.y-float(furniture.y),"facing":6})
	# Isolated in-memory configuration: user's project settings remain untouched.
	furniture.angle=0; furniture.flip_x=false; furniture.flip_y=false
	runtime.cached={"schema_version":1,"actors":{},"rooms":{game.life.home_id:{"points":points}}}
	runtime.next_read=Time.get_ticks_msec()+60000
	game.v07_home.actor_position=at
	assert(game.v07_home.item_distance(furniture)<0.1,"E distance uses authored point")
	var assigned: Dictionary=game.life.lodge.assign_job(0,"fuel")
	if not assigned.ok: push_error(assigned.reason); game.free(); quit(1); return
	var job: Dictionary=game.life.lodge.room().job
	assert(job.stages.size()==3 and job.facing==6)
	game.v07_home.guest_positions["0"]=at
	game.life.lodge.tick(2.1)
	assert(job.stage==1 and game.wood==2,"pickup never charges resources")
	game.life.lodge.tick(21)
	assert(job.stage==2 and job.applied and game.wood==1,"work charges once")
	var saved=JSON.parse_string(JSON.stringify(job))
	game.life.lodge.room().job=saved
	assert(load("res://scripts/life/LodgeSaveSchema.gd").validate(game.life.state.data.community).is_empty())
	game.life.lodge.tick(2.1)
	assert(game.life.lodge.room().job.is_empty() and game.wood==1,"resume return stage without double charge")
	points[1].x=-5000
	assert(not game.life.lodge.assign_job(0,"fuel").ok,"unreachable point prevents task")
	assert(game.wood==1)
	var before: int=game.coins
	var controls=load("res://tools/LodgeTestControls.gd").new()
	controls.game=game
	game.add_child(controls)
	assert(not controls.is_processing(),"Test controls must not run against a normal user path")
	assert(game.coins==before)
	assert(not preload("res://scripts/life/TestTargetOverlay.gd").enabled)
	game.free()
	print("StudioWorkpointsTest PASS")
	quit()
