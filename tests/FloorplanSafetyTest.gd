extends SceneTree
var failures: Array[String] = []
func check(ok: bool, message: String):
	if not ok: failures.append(message)
func _initialize(): call_deferred("run")
func run():
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var life = game.life
	var home = game.v07_home
	var helper = load("res://scripts/life/FloorplanRooms.gd")
	var owner: Dictionary = life.state.data.properties[life.home_id]
	helper.install(owner,"dergah_2floor")
	var identifier: String = life.home_id
	var state_script = load("res://scripts/life/LifeState.gd")
	for malformed in [{},{"type":0},{"type":-1,"x":300,"y":300,"rotation":0},{"type":0,"x":"wrong","y":300,"rotation":0},{"type":0,"x":300,"y":300,"rotation":7}]:
		var save: Dictionary = life.state.snapshot()
		save.properties[identifier].floor_layouts["1"] = [malformed]
		check(not state_script.new().restore(save).is_empty(),"reject malformed upper furniture: "+str(malformed))
	var valid: Dictionary = life.state.snapshot()
	valid.properties[identifier].floor_layouts["1"] = [{"type":0,"x":300.0,"y":300.0,"rotation":0}]
	check(state_script.new().restore(valid).is_empty(),"accept legacy floor furniture")
	home.configure(owner.layout,false)
	game.inside_home = true
	if -1 not in owner.owners: owner.owners.append(-1)
	helper.switch_floor(home,1)
	var shelf: Dictionary = home.furniture.filter(func(item): return int(item.type)==6)[0]
	var shelf_id: String = life.library.shelf_id(shelf)
	home.actor_position = Vector2(shelf.x,shelf.y)+Vector2(0,50)
	game.coins = 10000
	game.wood = 10000
	game.stone = 10000
	check(life.hidden_rooms.build(shelf_id).ok,"build actual hidden room upstairs")
	var secret: Dictionary = life.state.data.properties.get(identifier+".ritual",{})
	check(not secret.is_empty(),"hidden property created")
	for field in ["floorplan","floor_layouts","floor_doors","active_floor","ready_preset"]:
		check(not secret.has(field),"hidden room does not inherit "+field)
	check(life.hidden_rooms.traverse(shelf_id).ok,"enter actual hidden room")
	check(home.floorplan_id.is_empty() and home.current_floor==0,"secret room has no parent floors")
	check(home.furniture.is_empty(),"secret ritual room starts empty")
	home.furniture.append({"type":0,"x":300.0,"y":300.0,"rotation":0})
	life.capture_home()
	check(owner.floor_layouts["1"].size()>1,"secret layout cannot replace parent upper furniture")
	game.free()
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("PASS FloorplanSafetyTest")
	quit(0 if failures.is_empty() else 1)
