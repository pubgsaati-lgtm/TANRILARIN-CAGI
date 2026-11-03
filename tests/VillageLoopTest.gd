extends SceneTree
var failures: Array = []
func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)
func _initialize(): call_deferred("run")
func run():
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.voice_enabled = false
	var life = game.life
	var outlook = load("res://scripts/life/WorldOutlook.gd").new()
	outlook.setup(life)
	check(outlook.cards().size()==10,"ten connected world topics")
	life.open("outlook")
	check(life.panel.body.get_child_count()==12,"world overview renders ten cards")
	life.close()
	var travel = load("res://scripts/life/TravelConditions.gd").new()
	travel.setup(life)
	game.climate.rain=0.0
	game.climate.snowfall=0.0
	game.climate.wind=0.0
	var clear_minutes = travel.minutes()
	game.climate.rain=1.0
	game.climate.wind=1.0
	check(travel.minutes()>clear_minutes,"bad weather affects travel time")
	check(travel.pace()<1.0,"same weather affects walking journey")
	game.climate.rain=0.0
	game.climate.wind=0.0
	check(travel.minutes()==clear_minutes,"clear weather restores travel")
	var consent = load("res://scripts/life/DutyConsent.gd").new()
	consent.setup(life)
	var person = game.villagers[0]
	person.data.follower=true
	person.data.trust=80
	person.data.loyalty=80
	person.data.life_hunger=0
	person.data.life_statuses={}
	person.data.age=30
	person.data.education={"faith":0}
	check(not consent.evaluate(person.data,"teacher").ok,"untrained teacher refuses")
	person.data.education.faith=20
	check(consent.evaluate(person.data,"teacher").ok,"qualified willing teacher accepts")
	person.data.life_hunger=90
	check(not consent.evaluate(person.data,"host").ok,"hungry member refuses")
	check(consent.evaluate(person.data,"").ok,"can always relinquish duty")
	person.data.life_hunger=0
	person.data.trust=10
	check(not consent.evaluate(person.data,"host").ok,"low trust blocks delegation")
	var road = life.road_discoveries
	check(not road.choose("old_mill",2).ok,"road discovery cannot be done remotely")
	life.journey.data().active=true
	life.journey.data().x=road.PLACES.old_mill.x
	life.journey.data().y=road.PLACES.old_mill.y
	game.omens.rules.set_amount("goods.plank",0)
	check(not road.choose("old_mill",2).ok,"discovery has material cost")
	game.omens.rules.set_amount("goods.plank",3)
	var bread: int = life.economy.count("food.bread")
	check(road.choose("old_mill",2).ok,"physical road discovery completes")
	check(life.economy.count("goods.plank")==1 and life.economy.count("food.bread")==bread+2,"road reward and cost balanced")
	check(not road.choose("old_mill",2).ok,"discovery cannot be farmed")
	life.journey.data().active=false
	var saved = life.state.snapshot()
	check(life.state.restore(saved).is_empty(),"existing save survives world overview")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("VillageLoopTest PASS")
	quit(0 if failures.is_empty() else 1)
