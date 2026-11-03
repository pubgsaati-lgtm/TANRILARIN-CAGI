extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(value: bool, text: String) -> void:
	if not value: failures.append(text)
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.voice_enabled = false
	game.coins = 200
	game._v07_action("home_buy",{})
	game._v07_enter_home()
	var life = game.life
	var chat = life.conversation
	check(chat.start().ok,"start authorized room")
	check(not chat.set_topic("own","missing").ok,"unpublished religion unavailable")
	chat.set_topic("health")
	check(chat.send("Şifa ve bakım üzerine konuşalım.","normal",50).ok,"first message")
	check(chat.player_speaking(),"accepted message animates speaker even with voice disabled")
	chat.speech_seconds=0
	check(not chat.player_speaking(),"speaker returns to idle when speech ends")
	var meeting_id: String = life.community.data().broadcast.meeting
	check(chat.send("Sorusu olanları dinliyorum.","normal",50).ok,"second message same session")
	check(life.community.data().broadcast.meeting==meeting_id,"message does not create duplicate meeting")
	chat.keep_alive(life.state.now()+240)
	check(float(life.state.data.meetings[meeting_id].duration)>240,"open conversation survives time progression")
	check(chat.data().pending.is_empty(),"absent NPC cannot ask")
	var person = game.villagers[0]
	person.data.life_statuses = {}
	game.v07_home.guest_frame = [{"id":0,"x":640,"y":400}]
	game.v07_home.guest_positions["0"] = Vector2(640,400)
	check(chat.question_for(person).is_empty(),"healthy NPC cannot request healing")
	life.requests.add_status(person.data,"illness",30,-1)
	game.v07_home.guest_frame.append({"id":1,"x":650,"y":400})
	game.v07_home.guest_positions["1"]=Vector2(650,400)
	chat.ask_next()
	var shared_question=str(chat.data().pending.topic.id)
	check(chat.QUESTIONS.seen(chat.data().asked,str(game.villagers[1].data.uid),shared_question),"present listener remembers another person's question")
	check(not chat.QUESTIONS.seen(chat.data().asked,str(game.villagers[2].data.uid),shared_question),"absent NPC does not magically hear question")
	game.v07_home.guest_frame.pop_back()
	game.v07_home.guest_positions.erase("1")
	check(not chat.data().pending.is_empty(),"present ill NPC asks")
	var before: int = int(person.data.trust)
	check(chat.answer(0).ok,"answer accepted")
	check(int(person.data.trust)>before,"empathetic answer affects trust")
	check(life.requests.has_status(person.data,"illness"),"words do not magically heal")
	before = int(person.data.trust)
	check(not chat.answer(0).ok and int(person.data.trust)==before,"duplicate answer has no reward")
	check(not chat.data().pending.is_empty(),"need discussion remains open after answer")
	chat.finish_turn()
	chat.ask_next()
	check(chat.data().pending.is_empty(),"same question cannot be farmed")
	var answered_keys=chat.data().asked.duplicate(true)
	game.day+=1
	var next_question=chat.question_for(person)
	check(not next_question.is_empty(),"next visit offers a different unresolved question")
	check(not chat.QUESTIONS.seen(answered_keys,str(person.data.uid),str(next_question.get("id",""))),"next visit does not repeat saved question")
	check(life.state.restore(life.state.snapshot()).is_empty(),"question history reloads")
	check(chat.question_for(person).get("id","")==next_question.get("id",""),"reload preserves next question")

	chat.set_topic("mercy")
	person.data.education = {"faith":80}
	check(str(chat.question_for(person).id).begins_with("mercy:"),"education does not replace the selected topic")
	chat.ask_next()
	before = int(person.data.interest)
	check(chat.answer(1).ok and int(person.data.interest)<before,"dismissive answer alienates NPC")
	chat.set_topic("aid")
	person.data.money = 10000
	check(chat.question_for(person).is_empty(),"wealthy NPC does not request money")
	life.faith_books.data().books["42"] = {"kind":"sacred","title":"Yolumuz","pages":["Komşunun hakkını gözet."],"rules":[],"contribution":{},"revision":1}
	game.cult_created = true
	check(chat.set_topic("own","42").ok and chat.excerpt()=="Komşunun hakkını gözet.","own religion uses actual published pages")
	life.conversation_panel.open_chat()
	check(life.conversation_panel.visible and game.v07_home.visible and not life.panel.visible,"nonmodal panel preserves room")
	check(life.state.restore(life.state.snapshot()).is_empty(),"conversation survives valid save schema")
	check(life.community.install("microphone").ok and life.community.install("speaker").ok,"buy room audio equipment")
	check(life.broadcast_equipment.microphone_near(),"new microphone is placed beside player")
	game.v07_home.actor_position += Vector2(250,0)
	check(not chat.send("Uzak mikrofon denemesi.","speaker",50).ok,"cannot speak through distant microphone")
	check(life.broadcast_equipment.move_microphone().ok,"owner can reposition microphone")
	check(chat.send("Mikrofon yanımda.","speaker",50).ok,"near microphone routes to speakers")
	var restored: Dictionary = life.state.snapshot()
	restored.community.conversation.log = "broken"
	check(not life.state.restore(restored).is_empty(),"malformed conversation rejected")
	chat.end()
	check(not chat.data().active and life.community.data().broadcast.is_empty(),"end stops broadcast")
	check(not chat.player_speaking() and chat.speech_seconds==0,"end clears transient speaking state")
	game.free()
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("LiveConversationTest PASS")
	quit(0 if failures.is_empty() else 1)
