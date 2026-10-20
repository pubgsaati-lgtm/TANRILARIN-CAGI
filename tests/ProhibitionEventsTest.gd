extends SceneTree
var game
var failures:Array[String]=[]
func _initialize() -> void: call_deferred("run")
func check(value:bool,message:String) -> void:
	if not value: failures.append(message)
func run() -> void:
	game=load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	await physics_frame
	game.set_process(false); game.life.set_process(false); game.player.set_physics_process(false)
	for person in game.villagers:
		person.set_process(false); person.visible=false
	game.cult_created=true
	game.inside_home=false
	var d=game.life.doctrine
	check(d.rule("Şiddete başvurma","violence",true).ok,"publish violence")
	check(d.rule("Başkasının kitabını alma","theft",true).ok,"publish theft")
	check(d.rule("Gündüz ekmek yeme","fasting",true,6,18,"","food.bread").ok,"publish filtered fasting")
	check(d.rule("Yalan söyleme","custom",true).ok,"custom remains announcement")
	check(not d.rule("Yanlış saat","fasting",true,6,6).ok,"reject equal fasting boundaries")
	check(not d.rule("Yanlış eşya","fasting",true,6,18,"","food.water").ok,"reject unsupported filter")
	game.minute=6*60-1
	check(d.active_rule("fasting","player","food.bread").is_empty(),"before fasting start")
	game.minute=6*60
	check(d.active_rule("fasting","player","food.bread")=="rule_3","inclusive fasting start")
	check(d.active_rule("fasting","player","food.cooked_meat").is_empty(),"unmatched food allowed")
	game.minute=18*60
	check(d.active_rule("fasting","player","food.bread").is_empty(),"exclusive fasting end")
	game.minute=12*60
	game.player.position=Vector2(1250,900)
	var observer=game.villagers[1]
	observer.position=Vector2(1310,900); observer.visible=true; observer.data.inside=false; observer.move_mode="routine"
	game.life.state.data.known_people[str(observer.data.uid)]=true
	observer.position=Vector2(1800,900)
	check(not d.event("hit"),"remote witness cannot know violence")
	observer.position=Vector2(1310,900)
	var wall:=StaticBody2D.new(); wall.collision_layer=2; wall.collision_mask=0
	var collision:=CollisionShape2D.new(); var shape:=RectangleShape2D.new(); shape.size=Vector2(10,100)
	collision.shape=shape; wall.add_child(collision); wall.position=Vector2(1280,900); game.add_child(wall)
	await physics_frame
	check(not d.event("hit"),"wall blocks violence witness")
	wall.queue_free()
	await physics_frame
	await physics_frame
	var trust:int=observer.data.trust
	observer.move_mode="attack"
	check(d.event("hit"),"actual combat participant can witness hit")
	check(observer.data.trust==maxi(0,trust-3),"leader hypocrisy costs trust")
	check(not d.event("hit") and observer.data.trust==maxi(0,trust-3),"no repeated combat tick penalty")
	observer.move_mode="routine"
	check(not d.event("lie"),"no inferred natural language enforcement")
	check(not d.event("consume",null,"food.water"),"water outside food restriction")
	check(not d.event("consume",null,"food.cooked_meat"),"item filter respected")
	game.life.needs.initialize(); game.life.state.data.needs.player.hunger=50
	game.omens.rules.set_amount("food.bread",2)
	var before:int=d.data().history.size()
	check(game.life.needs.consume("food.bread").ok,"actual food consumption succeeds")
	check(d.data().history.size()==before+1,"successful consumption emits fasting violation")
	check(game.life.needs.consume("food.bread").ok and d.data().history.size()==before+1,"repeat consumption has no duplicate penalty")
	check(d.event("steal",null,"book_test"),"theft event witnessed")
	check(not d.event("steal",null,"book_test"),"theft cannot repeat penalty")
	observer.data.follower=true
	check(d.exception("rule_1",int(observer.data.id),"Savunma görevi").ok,"reasoned violence exemption")
	var other=game.villagers[2]; other.position=Vector2(1320,900); other.visible=true; other.data.inside=false
	check(not d.event("hit",observer),"exempt follower does not violate")
	check(d.revoke_exception("rule_1",str(observer.data.uid)).ok,"exemption revocable")
	check(d.event("hit",observer),"follower hit has local witnesses")
	var schema=preload("res://scripts/life/DoctrineSchema.gd")
	check(schema.valid(d.data()),"new policies schema valid")
	var legacy:Dictionary=d.data().duplicate(true)
	for entry in legacy.rules.values(): entry.erase("item_filter")
	check(schema.valid(legacy),"old saves need no item filter migration")
	var broken:Dictionary=d.data().duplicate(true); broken.rules.rule_3.item_filter=42
	check(not schema.valid(broken),"invalid filter type rejected")
	broken=d.data().duplicate(true); broken.rules.rule_3.kind="imagined"
	check(not schema.valid(broken),"unknown executable policy rejected")
	var snapshot:Dictionary=game.life.state.snapshot()
	check(game.life.state.restore(snapshot).is_empty(),"new rules save roundtrip")
	check(d.data().rules.size()==4,"all announcements preserved")
	game.free()
	for failure in failures: push_error(failure)
	print("PROHIBITION_EVENTS: %d failures" % failures.size())
	quit(1 if not failures.is_empty() else 0)
