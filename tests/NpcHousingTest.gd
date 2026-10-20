extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var life = game.life
	life.community.enable()
	game.coins = 100
	life.housing.expand()
	var person: Dictionary = game.villagers[0].data
	person.money = 150
	var money_before: int = person.money
	var unlisted_home_rejected: bool = not life.households.rent("karakuyu.founder_home","karakuyu",0).ok
	unlisted_home_rejected = unlisted_home_rejected and person.money == money_before and life.state.data.properties["karakuyu.founder_home"].residents.is_empty()
	if not unlisted_home_rejected: push_error("Unlisted inherited player home must not be rented or charge an NPC")
	life.state.data.properties["karakuyu.home_0"].damage = 50
	life.state.data.properties["karakuyu.spare"].residents = [1]
	life.households.advance(life.state.now()+1440)
	var plot: Dictionary = life.state.data.properties["karakuyu.district_3"]
	var success: bool = unlisted_home_rejected and plot.owners == [0] and plot.has("construction")
	if not success: push_error("Purchase state: "+str(plot))
	for step in range(1,6):
		life.supply.advance(life.state.now()+1440+step*360)
		life.construction.advance(life.state.now()+1440+step*360)
	success = success and plot.built
	if not plot.built: push_error("Construction state: "+str(plot))
	life.households.advance(life.state.now()+4320)
	success = success and game.villagers[0].data.residence=="karakuyu.district_3"
	success = success and game.villagers[1].data.get("residence","")=="karakuyu.district_3"
	if not success: push_error("Residences: "+str(game.villagers[0].data.get("residence",""))+" / "+str(game.villagers[1].data.get("residence","")))
	var validator = load("res://scripts/life/LifeState.gd").new()
	success = success and validator.restore(life.state.snapshot()).is_empty()
	game.free()
	if success: print("NpcHousingTest PASS")
	else: push_error("NPC land purchase, construction or family move failed")
	quit(0 if success else 1)
