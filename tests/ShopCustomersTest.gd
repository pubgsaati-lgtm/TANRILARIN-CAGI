extends SceneTree
var failures=[]
func check(ok: bool,label: String):
	if not ok: failures.append(label)
func _initialize(): call_deferred("run")
func run():
	var game=load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	for person in game.villagers: person.set_process(false)
	var life=game.life
	var shop="karakuyu.market"
	var door=life.visits.shop_door(shop)
	var owner=life.visits.resident(door)
	game.minute=600
	owner.data.dead=false; owner.data.inside=false; owner.visible=true; owner.move_mode="routine"
	owner.position=life.visits.door_point(door)
	var person=game.villagers[0] if game.villagers[0]!=owner else game.villagers[1]
	person.data.inside=false; person.data.dead=false; person.visible=true
	person.data.money=100; person.data.daily_purchase=-1; person.data.personal_stock={}
	person.position=owner.position+Vector2(0,200)
	check(not life.shop_customers.begin(person,shop),"cannot enter from afar")
	person.position=owner.position+Vector2(0,35)
	check(not life.daily.purchase(person,shop),"closed building purchase cannot happen outside")
	person.simulation_paused=false
	person.position=owner.position+Vector2(0,80)
	person.go_to(life.shop_customers.entrance(door),"market")
	for step in range(200):
		person._process(0.05)
		if life.shop_customers.begin(person,shop): break
	check(life.shop_customers.contains(person),"walks to occupied shop door and enters without pushing keeper")
	check(not person.visible,"exterior body hidden only during visit")
	check(life.shop_customers.room_people(shop).size()==1,"same customer visible inside shop")
	var money=int(person.data.money)
	life.shop_customers.tick(3)
	check(person.data.money==money,"no instant purchase")
	life.shop_customers.tick(4)
	var after=int(person.data.money)
	check(after<money,"counter visit purchases real stock")
	life.shop_customers.tick(3)
	check(person.data.money==after,"purchase not repeated")
	life.shop_customers.tick(7)
	check(person.visible and not life.shop_customers.contains(person),"exits through shop door")
	check(person.position.distance_to(owner.position)<=110,"exit remains at real door")
	game.queue_free(); await process_frame
	if failures.is_empty(): print("ShopCustomersTest PASS"); quit(0)
	else: print("FAIL: ",failures); quit(1)
