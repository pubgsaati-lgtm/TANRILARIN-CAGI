extends SceneTree
var failures: Array[String] = []
func check(ok: bool,message: String):
	if not ok: failures.append(message)
func _initialize(): call_deferred("run")
func run():
	var plans = load("res://scripts/life/FloorplanRooms.gd")
	for n in range(1,6):
		var key := "anatolian_"+str(n)
		var old: Dictionary = {"floorplan":key,"shell_revision":2,"floor_layouts":{"0":[{"token":"keep"}]},"floor_doors":{}}
		var floors: Array = plans.catalog()[key+"_v2"].floors
		old.floor_layouts["1"] = plans.items(floors[1].get("items",[]),"ready_f1_") if floors.size()>1 else []
		var edited: Dictionary = old.duplicate(true)
		edited.floor_layouts["1"].append({"token":"custom furniture"})
		plans.upgrade_upper(edited)
		check(edited.shell_revision==2,"edited floor retained "+key)
		var book_owner: Dictionary = old.duplicate(true)
		plans.upgrade_upper(book_owner,true)
		check(book_owner.shell_revision==2,"physical books preserve old shelves")
		plans.upgrade_upper(old)
		check(old.shell_revision==3 and old.floor_layouts["1"].is_empty(),"default upper upgraded "+key)
		check(old.floor_layouts["0"]==[{"token":"keep"}],"ground preserved "+key)
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.inside_home = true
	var home = game.v07_home
	var property: Dictionary = game.life.state.data.properties[game.life.home_id]
	property.erase("floorplan")
	property.owners = [-1]
	plans.install(property,"anatolian_2")
	home.configure(property.layout,false)
	var item: Dictionary = plans.catalog().anatolian_1.floors[0].items[0].duplicate(true)
	item = game.life.interiors.furniture_defaults(item)
	game.life.interiors.rooms[game.life.home_id+".floor_1"] = [item]
	plans.switch_floor(home,1)
	check(home.furniture.size()==1,"toolkit upper furniture")
	check(property.floor_layouts["0"].is_empty(),"upper furniture does not enter ground")
	plans.switch_floor(home,0)
	check(home.furniture.is_empty(),"ground remains empty")
	plans.switch_floor(home,1)
	check(home.furniture.size()==1,"upper roundtrip retained")
	for n in range(1,6):
		property.erase("floorplan")
		plans.install(property,"anatolian_"+str(n))
		home.configure(property.layout,false)
		plans.switch_floor(home,1)
		var floor: Dictionary = plans.floor_data(home)
		for passage in floor.get("passages",[]):
			home.actor_position = plans.area(passage.rect).get_center()
			check(plans.interact(home),"balcony transition")
			check(home.walkable(home.actor_position),"balcony arrives on floor")
		var plate = load("res://scripts/visual/InteriorBackplate.gd").new()
		plate.configure_environment(floor.presentation,0.0,1.0)
		check(plate.material.get_shader_parameter("night_texture")!=null,"night texture loads")
		check(plate.material.get_shader_parameter("rain")==1.0,"rain enabled")
		plate.configure_environment(floor.presentation,1.0,0.0)
		check(plate.material.get_shader_parameter("rain")==0.0,"rain stops")
		plate.configure_environment({},1.0,0.0)
		check(plate.material==null,"weather cleared on other floors")
		plate.free()
	game.free()
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("PASS UpperHouseRuntimeTest")
	quit(0 if failures.is_empty() else 1)
