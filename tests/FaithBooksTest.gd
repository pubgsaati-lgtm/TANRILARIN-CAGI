extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	if game.life.get("faith_books")==null:
		push_error("Missing sacred books and sourced question pack")
		quit(1)
		return
	var kit = game.life.faith_books
	check(kit.questions.size()>=6,"sourced initial question pack loaded")
	game.cult_created = true
	game.books.append({"id":81,"title":"Yol Kitabı","pages":["Gece dinlen, gündüz yardımlaş."],"copies":1,"author":"player"})
	check(kit.publish(81,"sacred").ok,"own completed book becomes sacred edition")
	check(not kit.publish(81,"sacred").ok,"same edition cannot publish twice")
	check(not kit.publish(91001,"sacred").ok,"father book cannot be claimed")
	check(kit.add_rule(81,"Gece evinde kal","curfew",22,6).ok,"structured rule binds to real curfew")
	check(kit.data().editions[0].snapshot.rules.is_empty(),"older sacred edition remains immutable")
	check(not kit.add_rule(81,"Yanlış saat","curfew",22,22).ok,"invalid rule is rejected")
	game.books.append({"id":82,"title":"Açıklamalar","pages":["Kısa açıklama"],"copies":1,"author":"player"})
	check(kit.publish(82,"religious").ok,"religious book is distinct")
	check(not kit.add_rule(82,"Gece","curfew",22,6).ok,"religious explanation cannot create obligations")
	var person = game.villagers[1]
	person.data.dead = false
	person.data.education = {"faith":40}
	person.data.curiosity = 80
	game.life.state.data.known_people[str(person.data.uid)] = true
	person.position = Vector2(1250,1000)
	person.visible = true
	person.move_mode = "routine"
	game.player.position = Vector2(2200,1500)
	var qid: String = kit.questions.keys()[0]
	check(not kit.reply(int(person.data.id),qid,"explain").ok,"remote religious response blocked")
	game.player.position = person.position+Vector2(0,20)
	var trust: int = person.data.trust
	check(kit.evaluate(qid,"merhamet zorla değil değil ama")=="unclear","unrecognized prose is not marked wrong")
	check(kit.evaluate(qid,str(kit.questions[qid].correct))=="explain","known full answer recognized")
	check(kit.reply(int(person.data.id),qid,"explain").ok,"nearby sourced answer works")
	check(not kit.reply(int(person.data.id),qid,"explain").ok and person.data.trust==trust+2,"repeat cannot farm trust")
	person.data.read_books["81"] = true
	person.data.follower = true
	person.data.loyalty = 70
	game.minute = 23*60
	check(not game.life.doctrine.route(person),"unjoined follower does not inherit a sacred-book obligation")
	var rule_id: String = kit.data().books["81"].rules[0]
	var revision: int = kit.data().books["81"].revision
	check(game.life.doctrine.rule("Gece dinlen", "curfew",true,21,6,rule_id).ok,"existing doctrine editor can revise bound rule")
	check(kit.data().books["81"].revision==revision+1,"ordinary rule edits create a sacred edition")
	person.data.age = 30
	person.data.trust = 60
	person.data.interest = 60
	person.data.doubt = 10
	person.data.follower = false
	check(kit.join(int(person.data.id),81).ok and not person.data.follower,"faith membership does not grant discipleship")
	game.minute = 23*60
	check(game.life.doctrine.route(person),"believing non-disciple follows bound curfew")
	game.minute = 12*60
	check(not game.life.doctrine.route(person),"curfew does not apply at noon")
	check(kit.contribution(81,3,7).ok,"contribution command published")
	person.data.money = 20
	kit.data().members[str(person.data.uid)].joined = int(game.life.state.now()/1440)-7
	var coins: int = game.coins
	kit.tick(5)
	check(person.data.money==17 and game.coins==coins+3,"contribution transfers real money")
	kit.tick(5)
	check(person.data.money==17 and game.coins==coins+3,"contribution cannot repeat in same interval")
	kit.data().payments[str(person.data.uid)] -= 7
	person.data.money = 6
	kit.tick(5)
	check(person.data.money==6,"poverty exemption preserves reserve")
	check(kit.clear_contribution(81).ok and kit.data().books["81"].contribution.is_empty(),"contribution can be revoked without losing history")
	var other_id: String = kit.questions.keys()[1]
	var uncertain: int = person.data.trust
	check(kit.reply(int(person.data.id),other_id,"unknown").ok and person.data.trust==uncertain,"honest uncertainty is not punished")
	var start_trust: int = person.data.trust
	kit.reply(int(person.data.id),kit.questions.keys()[2],"explain")
	kit.reply(int(person.data.id),kit.questions.keys()[3],"explain")
	check(person.data.trust==start_trust+2,"total positive trust capped at four per NPC/day")
	var before_wrong: int = person.data.trust
	kit.reply(int(person.data.id),kit.questions.keys()[4],"contradict")
	check(person.data.trust==before_wrong-2,"knowledgeable NPC recognizes explicit contradiction")
	game.life.panel.open_page("faith_rule",{"book":81})
	check(not game.life.panel.heading.text.contains("_"),"rule page has a readable title")
	game.life.panel.hide()
	game._v07_enter_home()
	for item in game.v07_home.furniture:
		if game.v07_home.is_writing_desk(item):
			game.v07_home.actor_position=Vector2(item.x,item.y)+Vector2(0,25)
			break
	var written_id: int = game.next_book_id
	var payload := {"title":"Dinî açıklamalar","pages":["İnsanları dinle ve onların sorularını sabırla cevapla. ".repeat(10)],"faith_kind":"religious"}
	check(game.life.activities.start("finish_book",payload).ok,"religious manuscript uses actual writing activity")
	game.life.activities.advance(game.life.state.now(),game.life.state.now()+180)
	check(kit.data().books.get(str(written_id),{}).get("kind","")=="religious","completed writing automatically classifies selected book type")
	game.v07_hub.book_kind.select(2)
	check(int(game.v07_hub.draft_snapshot().get("faith_kind",-1))==2,"book type included in saved draft")
	game.active_save_path = "user://tanrilarin_cagi_slot_765_432_0.json"
	game._save_game()
	kit.data().books.clear()
	game._load_game()
	check(kit.data().books.has("81"),"sacred edition survives disk reload")
	check(kit.data().answers.has(str(person.data.uid)+":"+qid),"answer ledger survives reload")
	check(not load("res://scripts/life/FaithBooksSchema.gd").valid({"books":[]}),"malformed state rejected")
	game.queue_free()
	await process_frame
	for failure in failures: push_error(failure)
	print("FaithBooksTest: ",failures.size()," failures")
	quit(0 if failures.is_empty() else 1)
