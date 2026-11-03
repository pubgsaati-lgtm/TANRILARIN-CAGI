extends SceneTree
var failures: Array[String]=[]
func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game=load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.voice_enabled=false
	check(load("res://tools/ConversationPlaytest.gd").prepare(game),"ten guests in authored lodge")
	game.v07_home.set_process(false)
	var life=game.life
	var chat=life.conversation
	life.state.data.properties[life.home_id].building_kind="dergah"
	life.state.data.properties[life.home_id].owners=[-1]
	chat.social.reset()
	chat.speech_seconds=0
	chat.finish_turn()
	chat.social.greet(1)
	chat.social.greet(2)
	chat.social.tick(0.1)
	check(chat.social.speaking==1 and chat.social.queue.size()==1,"greetings serialized")
	chat.social.tick(10)
	check(chat.social.speaking==-1,"quiet pause between guests")
	chat.social.tick(2.1)
	check(chat.social.speaking==2 and game.villagers[1].bubble_timer==0,"previous speaker stopped")
	chat.social.reset()
	chat.give_floor(1)
	check(not chat.give_floor(2).ok,"pending speaker cannot be replaced")
	chat.answer(0)
	check(chat.social.speaking==-1 and not chat.social.queue.is_empty(),"answer reply waits for player speech")
	chat.social.tick(0.1)
	check(chat.social.speaking==-1,"no simultaneous NPC response")
	chat.speech_seconds=0
	chat.social.tick(1)
	check(chat.social.speaking==1,"NPC reply after player finished")
	var social=load("res://scripts/life/LodgeSocial.gd")
	var near={"x":640,"y":300}
	var rear={"x":640,"y":500}
	check(social.seat_score({"trust":80},true,near,Vector2(640,200))<social.seat_score({"trust":80},true,rear,Vector2(640,200)),"familiar guest near host")
	check(social.seat_score({},false,rear,Vector2(640,200))<social.seat_score({},false,near,Vector2(640,200)),"stranger prefers rear")
	game.cult_created=true
	life.faith_books.data().books["987"]={"kind":"sacred","title":"Deneme öğreti","pages":["Komşuna yardım et."],"rules":[],"contribution":{},"revision":1}
	chat.set_topic("own","987")
	chat.data().serial=1
	var shelf=""
	for item in game.v07_home.furniture:
		if "bookshelf" in str(item.get("asset","")): item.type=6; item.behavior="bookshelf"
		if int(item.get("type",-1))==6: shelf=life.library.shelf_id(item); break
	check(not shelf.is_empty(),"real shelf exists")
	var copies: Dictionary=life.library.data().copies
	copies.test_loan={"book":987,"title":"Deneme öğreti","pages":["Komşuna yardım et."],"room":life.home_id,"shelf":shelf,"origin_room":"","origin_shelf":"","borrowed":false,"stolen":false}
	var count=copies.size()
	var borrowed: Dictionary=life.lodge.books.offer(3)
	check(borrowed.ok,"interested guest can borrow: "+borrowed.reason)
	if borrowed.ok:
		check(not life.lodge.books.offer(4).ok,"one copy cannot be reserved twice")
		check(copies.test_loan.room==life.home_id,"request does not teleport copy")
		var restore_errors: Array=life.state.restore(life.state.snapshot())
		check(restore_errors.is_empty(),"pickup reservation survives save: "+str(restore_errors))
		copies=life.library.data().copies
		var target: Dictionary=life.lodge.books.shelf_target(shelf)
		game.v07_home.guest_positions["3"]=Vector2(target.x,target.y)
		life.lodge.books.tick(2.1)
		check(copies.test_loan.room=="npc:"+str(game.villagers[3].data.uid),"physical pickup assigns existing copy")
		check(copies.size()==count,"no printed copy duplication")
		check(life.state.restore(life.state.snapshot()).is_empty(),"held loan survives save")
		copies=life.library.data().copies
		copies.test_loan.loan.due=life.state.now()
		life.lodge.books.adjust(game.v07_home.guest_frame)
		life.lodge.books.tick(2.1)
		check(copies.test_loan.room==life.home_id and copies.test_loan.shelf==shelf and not copies.test_loan.has("loan"),"same copy returned to original shelf")
		life.lodge.books.tick(10)
		check(copies.size()==count,"return is idempotent")
	for person in game.villagers:
		person.data.life_hunger=0; person.data.life_statuses={}; person.data.money=100
	game.villagers[5].data.life_hunger=70
	life.lodge.offer_private()
	life.lodge.dismiss_others()
	check(5 in life.lodge.private_offers and "5" not in chat.data().departures,"needy visitor stays")
	check(chat.data().departures.size()==9,"other guests walk toward exit")
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("LodgeSocialBooksTest PASS")
	quit(0 if failures.is_empty() else 1)
