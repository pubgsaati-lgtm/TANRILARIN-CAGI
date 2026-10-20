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
	check(life.get("demography")!=null,"demography module")
	if life.get("demography")!=null:
		var person: Dictionary = game.villagers[0].data
		var today := int(life.state.now()/1440)
		person.birth_day = today-15*360+1
		life.demography.advance(life.state.now())
		check(person.age==14 and not person.get("follower",false),"child eligibility")
		life.demography.advance(life.state.now()+1440)
		check(person.age==15,"birthday advances age")
		var heir: Dictionary = game.villagers[1].data
		heir.household_id = person.household_id
		person.money = 101
		var before := int(heir.money)
		person.dead = true
		person.death_cause = "illness"
		life.demography.advance(life.state.now())
		check(person.money==0 and int(heir.money)==before+101,"estate transferred without duplication")
		life.demography.advance(life.state.now())
		check(int(heir.money)==before+101,"inheritance exactly once")
		var child: Dictionary = game.villagers[2].data
		child.age = 10
		child.household_id = heir.household_id
		child.life_hunger = 50
		heir.personal_stock = {"food.bread":2}
		life.demography.guardian(child,"karakuyu")
		check(child.guardian_uid==heir.uid,"living family guardian")
		check(child.life_hunger==35 and heir.personal_stock["food.bread"]==1,"guardian feeds from real stock")
		var validator = load("res://scripts/life/LifeState.gd").new()
		check(validator.restore(life.state.snapshot()).is_empty(),"demography saves")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("DemographyTest PASS")
	quit(0 if failures.is_empty() else 1)
