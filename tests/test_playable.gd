extends SceneTree
var failures: Array[String]=[]
func check(condition: bool,message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var demo: Node=load("res://demo/Demo.tscn").instantiate()
	root.add_child(demo)
	await process_frame
	await physics_frame
	var start: Vector2=demo.player.position
	Input.action_press("move_right")
	await create_timer(.25).timeout
	Input.action_release("move_right")
	check(demo.player.position.x>start.x+20,"WASD input actually moves player")
	Input.action_press("move_up")
	Input.action_press("move_right")
	await physics_frame
	await physics_frame
	check(demo.player.velocity.length()<146,"Diagonal movement normalizes speed")
	Input.action_release("move_up")
	Input.action_release("move_right")
	demo.target_zoom=1.6
	await create_timer(.5).timeout
	var zoom_offset: Vector2=(demo.player.position-demo.camera.position)*demo.camera.zoom
	check(zoom_offset.y<300,"Zoom keeps player above the HUD")
	demo.target_zoom=.72
	demo.hud.toggle_panel("inventory")
	check(demo.blocked_by_ui,"Panel blocks movement")
	var panel_start: Vector2=demo.player.position
	Input.action_press("move_right")
	await create_timer(.12).timeout
	Input.action_release("move_right")
	check(demo.player.position.distance_to(panel_start)<1,"No unintended player movement under inventory")
	check(demo.inventory.move_item("bag",0,"armor"),"Actual demo equips iron armor")
	check(demo.visual._equipment.armor=="iron_cuirass","Model signal changes visible equipment")
	check(demo.inventory.move_item("bag",2,"weapon"),"Weapon equip through demo")
	check(demo.visual._equipment.weapon=="silver_sword","Weapon signal reaches visual")
	demo.hud.toggle_panel("inventory")
	demo._ability(2)
	await create_timer(.1).timeout
	check(demo.visual.current_action=="death" and demo.hp==0,"Death persists")
	demo._ability(3)
	check(demo.hp==100 and demo.visual.current_action!="death","Revive restores controllable actor")
	demo.climate.set_weather("snow")
	demo.climate.set_season(3)
	for door: Dictionary in demo.village.doors:
		var query:=PhysicsPointQueryParameters2D.new()
		query.position=door.position
		query.exclude=[demo.player.get_rid()]
		check(demo.player.get_world_2d().direct_space_state.intersect_point(query).is_empty(),"Door approach is not blocked: "+door.kind)
		demo.player.position=door.position
		demo._interact()
		await create_timer(.55).timeout
		check(demo.indoors and demo.current_building==door.kind,"Interaction enters "+door.kind)
		check(not demo.climate.snow.visible,"Outdoor weather hidden in "+door.kind)
		check(demo.player.get_parent()==demo.room.get_node("Actors"),"Interior depth order parent")
		demo.player.position=Vector2(0,255)
		Input.action_press("move_down")
		await create_timer(.8).timeout
		Input.action_release("move_down")
		check(not demo.indoors,"Walking through doorway returns safely: "+door.kind)
	check(demo.village.visible,"Village restored")
	check(demo.inventory.get_equipment().armor=="iron_cuirass","Equipment survives all six transitions")
	check(demo.inventory.get_equipment().weapon=="silver_sword","Weapon survives transitions")
	demo.queue_free()
	await process_frame
	print("PLAYABLE_TESTS: ", "PASS" if failures.is_empty() else failures)
	quit(0 if failures.is_empty() else 1)
