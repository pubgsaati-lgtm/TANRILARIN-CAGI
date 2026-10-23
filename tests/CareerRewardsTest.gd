extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(value: bool, message: String) -> void:
	if not value: failures.append(message)
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var life = game.life
	check(life.get("worship")!=null and life.get("career")!=null,"worship and career modules")
	if life.get("worship")!=null and life.get("career")!=null:
		game.coins = 500
		game._v07_action("home_buy",{})
		game._v07_enter_home()
		life.state.data.properties[life.home_id].building_kind = "mescit"
		# Exercise an explicitly configured private venue, independently of the
		# native public mosque now installed in every fresh game.
		life.worship.data().venues.clear()
		life.worship.data().planned.clear()
		life.state.data.meetings.clear()
		check(life.worship.enable(life.home_id).ok,"worship schedule enabled")
		var count: int = life.state.data.meetings.size()
		check(count>=5,"five daily worship times generated")
		life.worship.advance(life.state.now(),life.state.now())
		check(life.state.data.meetings.size()==count,"calendar idempotent")
		life.lessons.data().knowledge.faith = 30
		life.lessons.data().taught = 3
		game.respect = 50
		var official = game.villagers[0]
		official.visible = true
		official.move_mode = "routine"
		game._v07_home_action("exit",{})
		official.position = game.player.position
		life.state.data.known_people[str(official.data.uid)] = true
		var original_blocks: Array = game.world.property_footprints.duplicate()
		original_blocks.append_array(game.world.prop_footprints)
		check(life.career.accept(0).ok,"muhtar offers eligible imam role")
		check(life.career.get("rewards")!=null,"career rewards service")
		if life.career.get("rewards")!=null:
			var rewards = life.career.rewards
			var lodge: String = rewards.data().lodge
			check(rewards.equipped(),"robe and turban equipped on acceptance")
			check(game.player.get_node_or_null("CultRobe")!=null,"actual player robe overlay attached")
			check(rewards.has_key(lodge) and life.properties.can_enter(lodge),"persistent lodge key opens lodge")
			check(-1 not in life.state.data.properties[lodge].owners,"key grants use without title theft")
			var door := Vector2(life.state.data.properties[lodge].x,life.state.data.properties[lodge].y)
			var footprint := Rect2(door+Vector2(-82,-76),Vector2(164,46))
			for block in original_blocks: check(not footprint.grow(12).intersects(block),"lodge avoids existing obstacle footprints")
			check(not game.world.nav_grid.is_point_solid(Vector2i(door/32)),"lodge door walkable")
			check(not game.world.find_route(game.player.position,door).is_empty(),"lodge door reachable from official")
			check(life.gatherings.venue_valid(lodge),"lodge key permits sermon venue")
			check(life.state.data.properties[lodge].get("floorplan","")!="","lodge has real upstairs")
			check(life.career.capability("create_cult").ok,"acceptance unlocks founding")
			check(rewards.equip(false).ok and not rewards.equipped(),"old clothing recoverable")
			check(rewards.equip(true).ok and rewards.equipped(),"robe can be worn again")
			var count_before: int = life.state.data.properties.size()
			rewards.grant()
			check(life.state.data.properties.size()==count_before,"repeat grant creates no duplicate lodge")
		var chosen: Dictionary = {}
		for meeting in life.state.data.meetings.values():
			if meeting.has("worship"):
				chosen = meeting
				break
		chosen.status = "finished"
		life.state.data.properties[chosen.venue].capacity = 6
		check(life.gatherings.slots(chosen).size()<=6,"worship respects venue capacity")
		chosen.worship_minutes = chosen.duration
		chosen.leader_present = true
		var before: int = game.coins
		life.worship.advance(life.state.now(),life.state.now())
		check(game.coins>before,"completed duty pays")
		before = game.coins
		life.worship.advance(life.state.now(),life.state.now())
		check(game.coins==before,"duty pays once")
		var validator = load("res://scripts/life/LifeState.gd").new()
		check(validator.restore(life.state.snapshot()).is_empty(),"career state validates")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("CareerRewardsTest PASS")
	quit(0 if failures.is_empty() else 1)
