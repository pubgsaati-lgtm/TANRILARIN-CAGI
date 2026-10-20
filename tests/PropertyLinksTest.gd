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
	var property: Dictionary = life.state.data.properties["karakuyu.home_4"]
	game.player.position = Vector2(property.x,property.y)
	game.coins = 100
	var seller: Dictionary = game.villagers[4].data
	var money: int = seller.money
	check(life.properties.purchase("karakuyu.home_4").ok,"purchase succeeds")
	check(seller.money==money+24,"sale pays actual seller")
	check(property.price==0,"sold property no longer listed")
	check(life.get("property_links")!=null,"property transfer and hauling module exists")
	var empty_sale: Dictionary = life.state.data.properties["karakuyu.home_5"]
	empty_sale.price = 10
	empty_sale.layout = life.housing.basic_layout()
	empty_sale.furnished = true
	life.state.data.properties["karakuyu.spare"].owners = [5]
	life.storage.initialize()
	life.state.data.depots["karakuyu.home_5"].wood = 9
	game.player.position = Vector2(empty_sale.x,empty_sale.y)
	check(life.properties.purchase("karakuyu.home_5",false).ok,"unfurnished purchase")
	check(empty_sale.layout.is_empty(),"unfurnished title does not seize furniture")
	check(life.state.data.depots["karakuyu.spare"].wood==9,"seller retains actual stock")
	check(life.state.data.properties["karakuyu.spare"].get("packed_furniture",[]).size()==4,"furniture preserved as packed objects")
	var deceased: Dictionary = game.villagers[0].data
	life.operations.ensure_world()
	var heir: Dictionary = life.regions.people("sile")[3]
	heir.household_id = deceased.household_id
	game.villagers[1].data.household_id = "unrelated"
	heir.dead = false
	var inheritance: int = heir.money
	deceased.money = 21
	deceased.dead = true
	life.demography.settle(deceased,"karakuyu")
	check(heir.money==inheritance+21,"remote heir inherits coins")
	check(str(heir.uid) in life.state.data.properties["karakuyu.home_0"].get("owner_uids",[]),"remote title uses UID not colliding local id")
	check(3 not in life.state.data.properties["karakuyu.home_0"].owners,"unrelated local ID does not inherit")
	var remote_home: Dictionary = life.state.data.properties["karakuyu.home_0"]
	remote_home.residents = []
	var before_rent: int = heir.money
	game.villagers[6].data.money = 20
	check(life.households.rent("karakuyu.home_0","karakuyu",6).ok,"remotely inherited home can be rented")
	check(heir.money==before_rent+5,"rent reaches remote UID owner")
	var validator = load("res://scripts/life/LifeState.gd").new()
	check(validator.restore(life.state.snapshot()).is_empty(),"cross-village inheritance saves")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("PropertyLinksTest PASS")
	quit(0 if failures.is_empty() else 1)
