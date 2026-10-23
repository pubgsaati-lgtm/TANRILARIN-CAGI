extends SceneTree
var failures: Array[String] = []
func check(condition: bool, message: String) -> void:
	if not condition: failures.append(message)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	if not ResourceLoader.exists("res://scripts/life/SeasonalSurvival.gd"):
		push_error("Seasonal survival feature missing: exposure, preparation and shelter not implemented")
		quit(1)
		return
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var life = game.life
	var survival = load("res://scripts/life/SeasonalSurvival.gd").new()
	survival.setup(life)
	check(survival.resource_multiplier("field",90)==1.0 and survival.resource_multiplier("field",91)==0.5 and survival.resource_multiplier("field",180)==0.5 and survival.resource_multiplier("field",181)==1.0,"drought matches exact summer boundaries")
	survival.initialize()
	check(survival.outdoor_temperature(300.0)<survival.outdoor_temperature(900.0),"night must be colder than afternoon")
	check(survival.indoor_temperature(-12.0,{"built":true,"damage":0},true)>survival.indoor_temperature(-12.0,{"built":true,"damage":0},false),"real fuel must heat house")
	var child = game.villagers[1]
	var original_age: int = int(child.data.age)
	child.data.age = 12
	life.seasonal.record(child.data).cold = 100
	life.seasonal.record(child.data).shelter = life.households.home_of("karakuyu",int(child.data.id))
	child.move_mode = "routine"
	game._update_routines()
	check(child.move_mode=="home","cold children seek shelter before playground routine")
	child.data.age = original_age
	life.seasonal.record(child.data).cold = 0
	var person: Dictionary = game.villagers[1].data
	person.money = 10
	person.personal_stock = {}
	var seller: Dictionary = game.villagers[2].data
	seller.money = 20
	life.catalog.entries["seasonal.test"] = {"kind":"shop","region":"karakuyu","goods":{"goods.plank":{"buy":3,"sell":1,"stock":2}}}
	life.state.data.shops["seasonal.test"] = {"day":0,"stock":{"goods.plank":2}}
	life.workplace_staff.register("seasonal.test","karakuyu",2,"carpenter")
	check(survival.purchase(person,"karakuyu","goods.plank",2)==2,"preparation buys available goods")
	check(person.money==4 and seller.money==26 and life.state.data.shops["seasonal.test"].stock["goods.plank"]==0 and person.personal_stock["goods.plank"]==2,"purchase conserves money and goods")
	check(survival.purchase(person,"karakuyu","goods.plank",2)==0,"empty shop cannot mint goods")
	var subject := {"cold":0.0,"wet":0.0,"warning_at":-1.0,"temperature":0.0,"hardship":0.0,"aid_at":-1.0,"shelter":"","last_day":-1}
	check(not survival.expose(subject,-30.0,1.0,1.0,0.0,120.0,120.0),"first warning cannot immediately kill")
	check(subject.warning_at==120.0,"cold warning precedes mortality")
	check(survival.expose(subject,-30.0,1.0,1.0,0.0,120.0,600.0),"sustained unprotected cold becomes lethal")
	var warm := subject.duplicate(true)
	survival.expose(warm,20.0,0.0,0.0,0.0,120.0,720.0)
	check(warm.cold<subject.cold and warm.wet<subject.wet,"shelter dries clothes and reduces exposure")
	var original_properties: Dictionary = life.state.data.properties
	life.state.data.properties = {"private":{"region":"karakuyu","built":true,"damage":0,"residents":[8],"owners":[8],"building_kind":"house","capacity":8,"x":100,"y":100},"refuge":{"region":"karakuyu","built":true,"damage":0,"residents":[],"owners":[-1],"public_shelter":true,"for_rent":false,"building_kind":"mescit","capacity":1,"x":120,"y":120}}
	person.money = 0
	check(survival.shelter(person,"karakuyu")=="refuge","homeless seeks public shelter without taking occupied home")
	survival.record(person).shelter = "refuge"
	var homeless: Dictionary = game.villagers[3].data
	homeless.money = 0
	check(survival.shelter(homeless,"karakuyu").is_empty(),"full public shelter cannot exceed capacity")
	life.state.data.properties = original_properties
	person.personal_stock = {}
	seller.personal_stock = {"food.bread":8}
	survival.request_help(person,"karakuyu",1000)
	check(seller.personal_stock["food.bread"]==7 and person.personal_stock.get("food.bread",0)==1,"aid transfers actual neighbor stock")
	check(not survival.migration_ready(person),"aid request alone cannot trigger immediate migration")
	survival.record(person).hardship = 1440*survival.config.hardship_days
	check(survival.migration_ready(person),"sustained hardship after aid unlocks migration")
	check(survival.has_method("resource_multiplier") and survival.resource_multiplier("field",100)==0.5 and survival.resource_multiplier("field",10)==1.0,"summer drought lowers crop renewal only in summer")
	life.state.data.seasonal = load("res://scripts/life/SeasonalSurvivalSchema.gd").defaults(life.state.now())
	game.climate.temperature = -35
	game.day = 280
	var living_before := 0
	for actor in game.villagers:
		if not actor.data.get("dead",false): living_before += 1
	survival.advance(life.state.now(),life.state.now()+28800)
	var living_after := 0
	for actor in game.villagers:
		if not actor.data.get("dead",false): living_after += 1
	check(living_before==living_after,"unwarned villagers survive first long skip to allow intervention")
	check(survival.get("skip_interrupted")==true,"new thermal warning interrupts segmented time skip")
	var before: Dictionary = life.state.data.seasonal.duplicate(true)
	survival.advance(life.state.now(),life.state.now())
	check(life.state.data.seasonal==before,"repeated timestamp is idempotent")
	var schema = load("res://scripts/life/SeasonalSurvivalSchema.gd")
	check(schema.validate(life.state.data.seasonal).is_empty(),"valid seasonal state persists")
	var invalid: Dictionary = life.state.data.seasonal.duplicate(true)
	invalid.last_at = -2
	check(not schema.validate(invalid).is_empty(),"invalid elapsed time rejected")
	survival.open_panel()
	check(paused,"seasonal panel pauses world input")
	check(survival.panel.has_method("close"),"seasonal panel exposes modal close")
	if survival.panel.has_method("close"): survival.panel.close()
	check(not paused,"seasonal close restores prior running state")
	game.inside_home = false
	for steps in [1,720]:
		game.game_over = false
		game.player_hp = 100
		life.state.data.seasonal.player = schema.person()
		life.state.data.seasonal.player.cold = 2000.0
		life.state.data.seasonal.player.warning_at = 0.0
		for step in range(steps): survival._player(12.0/steps,10000.0+step*12.0/steps,-40.0)
		check(game.player_hp==99,"twelve lethal minutes cost one HP at bulk and frame-sized steps")
	check(schema.validate(life.state.data.seasonal).is_empty(),"fractional cold damage saves")
	life.state.data.seasonal.player.cold_damage = 0.5
	var saved: Dictionary = JSON.parse_string(JSON.stringify(life.state.data.seasonal))
	life.state.data.seasonal = saved
	survival._player(6.0,10020.0,-40.0)
	check(game.player_hp==98,"save reload retains pending half HP exposure")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("SeasonalSurvivalTest PASS")
	quit(0 if failures.is_empty() else 1)
