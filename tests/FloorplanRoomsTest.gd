extends SceneTree
var failures: Array[String] = []
func check(ok: bool, message: String):
	if not ok: failures.append(message)
func _initialize(): call_deferred("run")
func run():
	var script = load("res://scripts/life/FloorplanRooms.gd")
	if script==null:
		push_error("Floorplan runtime is missing")
		quit(1)
		return
	var property: Dictionary = {"layout":[],"owners":[7]}
	var plan: Dictionary = {"floors":[{"items":[{"type":6,"books":[42]}],"walls":[[400,190,14,140]],"doors":[{"id":"door","rect":[400,330,14,100]}]},{"items":[{"type":0}],"stairs":[]}]}
	check(script.install(property,"test",plan),"explicit installation")
	property.floor_layouts["0"][0].books.append(99)
	check(not script.install(property,"test",plan),"never reinitialize saved plan")
	check(property.floor_layouts["0"][0].books==[42,99],"preserve shelf edits")
	check(property.owners==[7],"ownership remains attached to property")
	check(script.floor_obstacles(plan.floors[0],{}).size()==2,"closed doors collide")
	check(script.floor_obstacles(plan.floors[0],{"door":true}).size()==1,"open doors release passage")
	property.floor_layouts["1"][0].x = 321
	check(not property.floor_layouts["0"][0].has("x"),"floors independent")
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var home = game.v07_home
	var life = game.life
	var owner: Dictionary = life.state.data.properties[life.home_id]
	var old_layout: Array = owner.layout.duplicate(true)
	home.configure(old_layout,false)
	check(home.floorplan_id.is_empty(),"legacy room not converted")
	script.install(owner,"dergah_2floor")
	home.configure(owner.layout,false)
	check(home.current_floor==0,"enter ground floor")
	var original_id: String = life.home_id
	home.furniture[0].books = [42,99]
	home.furniture[0].lamp_on = false
	check(script.switch_floor(home,1),"stairs reach upstairs")
	check(life.home_id==original_id,"stairs preserve property identity")
	check(home.furniture.any(func(item): return int(item.type)==0),"upstairs bed")
	game.inside_home = true
	if -1 not in owner.owners: owner.owners.append(-1)
	var shelf: Dictionary = home.furniture.filter(func(item): return int(item.type)==6)[0]
	var shelf_id: String = life.library.shelf_id(shelf)
	home.actor_position = Vector2(shelf.x,shelf.y)+Vector2(0,50)
	life.library.data().copies["floor_test"] = {"room":"bag","shelf":"","borrowed":false}
	check(life.library.deposit("floor_test",shelf_id).ok,"owned upstairs shelf accepts book")
	check(life.sleeping.sleep_minutes(1,false).ok,"upstairs owned property permits sleeping")
	check(script.switch_floor(home,0),"library downstairs check")
	check(not life.library.nearby_shelf(shelf_id),"upper shelf inaccessible downstairs")
	check(script.switch_floor(home,1),"library upstairs check")
	home.actor_position = Vector2(shelf.x,shelf.y)+Vector2(0,50)
	check(life.library.take("floor_test").ok,"upstairs physical book retrieved after roundtrip")
	life.library.data().copies.erase("floor_test")
	home.furniture[0].books = [123]
	script.capture(home)
	check(owner.layout[0].books==[42,99],"upstairs capture never overwrites ground")
	check(script.switch_floor(home,0),"stairs return downstairs")
	check(home.furniture[0].books==[42,99] and home.furniture[0].lamp_on==false,"ground edits survive roundtrip")
	check(script.switch_floor(home,1),"return upstairs")
	check(home.furniture[0].books==[123],"upstairs shelf edits survive")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(life.state.snapshot()))
	var restored = load("res://scripts/life/LifeState.gd").new()
	check(restored.restore(saved).is_empty(),"multi-floor save schema")
	check(int(restored.data.properties[original_id].floor_layouts["1"][0].books[0])==123,"upper books survive serialized save")
	for plan_id in script.catalog():
		owner.erase("floorplan")
		script.install(owner,plan_id)
		home.configure(owner.layout,false)
		for index in range(script.catalog()[plan_id].floors.size()):
			if index!=0: script.switch_floor(home,index)
			var floor: Dictionary = script.floor_data(home)
			for door in floor.get("doors",[]): owner.floor_doors[str(index)][str(door.id)] = true
			script.invalidate(home)
			check(home.walkable(home.ENTRY),"entry clear: "+plan_id)
			for room in floor.rooms:
				var bounds: Rect2 = script.area(room.rect)
				var reached: bool = false
				for y in range(int(bounds.position.y)+30,int(bounds.end.y)-15,20):
					for x in range(int(bounds.position.x)+30,int(bounds.end.x)-15,20):
						var start: Vector2 = home.ENTRY
						if room.get("outdoor",false) and not floor.get("passages",[]).is_empty():
							var destination: Array = floor.passages[0].destination
							start = Vector2(destination[0],destination[1])
						if not home.guest_route(start,Vector2(x,y)).is_empty():
							reached = true
							break
					if reached: break
				check(reached,"open door reaches room: "+plan_id+"/"+str(index)+"/"+str(room.id))
			for stair in floor.get("stairs",[]):
				check(not home.guest_route(home.ENTRY,script.area(stair.rect).get_center()).is_empty(),"stairs reachable: "+plan_id)
	owner.erase("floorplan")
	script.install(owner,"rich_1")
	home.configure(owner.layout,false)
	for entry in script.floor_data(home).doors: owner.floor_doors["0"][str(entry.id)] = false
	script.invalidate(home)
	var door: Dictionary = script.floor_data(home).doors[0]
	var door_rect: Rect2 = script.area(door.rect)
	var left: Vector2 = door_rect.get_center()-Vector2(40,0)
	var right: Vector2 = door_rect.get_center()+Vector2(40,0)
	check(home.guest_route(left,right).is_empty(),"closed door blocks NPC path")
	home.actor_position = left
	check(script.interact(home),"E opens nearby door")
	check(not home.guest_route(left,right).is_empty(),"opening invalidates navigation and permits path")
	check(script.interact(home),"E closes nearby door")
	check(home.guest_route(left,right).is_empty(),"closing invalidates navigation and blocks path")
	game.free()
	if failures.is_empty(): print("PASS FloorplanRoomsTest")
	else:
		for failure in failures: push_error(failure)
	quit(0 if failures.is_empty() else 1)
