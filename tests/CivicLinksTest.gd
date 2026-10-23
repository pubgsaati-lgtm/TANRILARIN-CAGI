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
	check(life.get("civic_links")!=null,"civic connections service")
	if life.get("civic_links")!=null:
		life.operations.ensure_world()
		life.civic_links.initialize()
		var officials: Dictionary = life.civic_links.officials()
		check(officials.has("karakuyu:central") and officials.has("sile:central"),"one representative per village")
		var official: Dictionary = life.operations.profile(officials["karakuyu:central"])
		check(not life.households.home_of("karakuyu",int(official.id)).is_empty(),"official has actual home")
		game.coins = 100
		life.districts.unlock()
		life.civic_links.initialize()
		check(officials.has("karakuyu:outer"),"expanded district has representative")
		check(officials.get("karakuyu:outer")!=officials.get("karakuyu:central"),"district representatives differ")
		game._v07_action("home_buy",{})
		game._v07_enter_home()
		var meeting: Dictionary = {}
		for candidate in life.state.data.meetings.values():
			if candidate.region==life.state.data.region_id and candidate.has("worship"):
				meeting = candidate
				break
		meeting.venue = life.home_id
		meeting.starts_at = life.state.now()
		meeting.status = "gathering"
		life.career.data().contract = {"region":life.state.data.region_id,"venue":life.home_id,"accepted":life.state.now(),"missed":0,"paid":0}
		check(not life.worship.present(meeting),"standing at doorway does not count as leading")
		game.v07_home.actor_position = life.worship.leader_position(life.home_id,life.state.data.region_id)
		check(life.worship.take_position().ok,"designated imam position reachable")
		check(life.worship.present(meeting),"leading at imam position counts")
		var follower = game.villagers[1]
		follower.data.follower = true
		follower.data.age = 26
		follower.data.loyalty = 80
		follower.data.employment = "unemployed"
		follower.data.life_hunger = 0
		follower.data.life_statuses = {}
		follower.data.escort_mode = "follow"
		follower.data.escort_region = "karakuyu"
		follower.simulation_paused = false
		life.escort.tick()
		for step in range(5000):
			follower._process(0.1)
			life.escort.tick()
			if follower.data.has("escort_home"): break
		check(follower.data.get("escort_home","")==life.home_id,"escort physically reaches home entrance")
		check(not follower.visible and not life.escort.guests([]).is_empty(),"escort rendered as interior guest")
		var validator = load("res://scripts/life/LifeState.gd").new()
		check(validator.restore(life.state.snapshot()).is_empty(),"official save compatibility")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("CivicLinksTest PASS")
	quit(0 if failures.is_empty() else 1)
