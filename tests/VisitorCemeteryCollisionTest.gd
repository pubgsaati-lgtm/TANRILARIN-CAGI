extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.life.population.invite("Terzi",1)
	await process_frame
	await physics_frame
	var visitors
	var graves
	for child in game.life.markers.get_children():
		if child.get_script()==load("res://scripts/life/VisitorVisual.gd"): visitors=child
		if child.get_script()==load("res://scripts/life/GraveVisual.gd"): graves=child
	if visitors.get_child_count()==0 or graves.get_child_count()==0:
		push_error("Visitor and cemetery must have physical bodies")
		quit(1)
		return
	var area: Rect2 = game.life.zones.bounds(game.life.state.data.region_id,"cemetery")
	var space = root.world_2d.direct_space_state
	for sample in [[area.position+area.size*Vector2(0.2,0.92),true],[area.position+area.size*Vector2(0.5,0.92),false],[area.get_center(),false]]:
		var query = PhysicsPointQueryParameters2D.new()
		query.position=sample[0]
		query.collision_mask=2
		if (not space.intersect_point(query).is_empty())!=sample[1]:
			push_error("Cemetery fence/gate footprint mismatch")
			quit(1)
			return
	var visitor_body = visitors.get_child(0)
	var visitor_query := PhysicsPointQueryParameters2D.new()
	visitor_query.position = visitor_body.global_position+Vector2(0,-10)
	visitor_query.collision_mask = 2
	var visitor_hit := false
	for hit in space.intersect_point(visitor_query):
		if hit.collider == visitor_body: visitor_hit = true
	if not visitor_hit:
		push_error("Visitor body does not block physics")
		quit(1)
		return
	var route: PackedVector2Array = game.world.find_route(area.get_center(),area.position+Vector2(area.size.x*0.5,area.size.y+50))
	if route.is_empty():
		push_error("Cemetery gate must remain reachable")
		quit(1)
		return
	for entry in game.life.population.data().visitors.values(): entry.status = "departed"
	visitors._process(0)
	await process_frame
	if visitors.get_child_count()!=0:
		push_error("Departed visitor left a ghost collider")
		quit(1)
		return
	game.queue_free()
	await process_frame
	print("VisitorCemeteryCollisionTest PASS")
	quit(0)
