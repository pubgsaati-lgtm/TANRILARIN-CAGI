extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(value: bool, label: String) -> void:
	if not value: failures.append(label)
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.voice_enabled = false
	var life = game.life
	var chat = life.conversation
	if not chat.has_method("waiting") or life.get("conversation_care")==null or not life.broadcast_equipment.has_method("set_enabled"):
		push_error("Batch update missing: turn queue, real aid/promises and equipment power")
		game.free(); quit(1); return
	game.coins = 200
	game._v07_action("home_buy",{})
	game._v07_enter_home()
	chat.start()
	chat.set_topic("food")
	game.v07_home.guest_frame = [{"id":0,"x":640,"y":400},{"id":1,"x":680,"y":400}]
	game.v07_home.guest_positions = {"0":Vector2(640,400),"1":Vector2(680,400)}
	game.v07_home.actor_position = Vector2(640,420)
	for id in [0,1]:
		game.villagers[id].data.life_hunger = 60
		life.state.data.known_people[str(game.villagers[id].data.uid)] = true
	chat.send("Aç olanların ihtiyacını konuşalım.","normal",50)
	check(chat.data().pending.is_empty(),"no forced question before giving floor")
	check(chat.waiting().size()==2,"two real waiting guests")
	check(chat.give_floor(1).ok and chat.data().pending.npc==1,"player chooses speaker")
	check(not chat.give_floor(0).ok,"no simultaneous speakers")
	var care = life.conversation_care
	check(care.promise(1,"food").ok,"real need promise")
	check(not care.promise(1,"food").ok,"duplicate promise rejected")
	game.omens.rules.set_amount("food.bread",2)
	check(care.help(1,"food").ok,"food given")
	check(life.economy.count("food.bread")==1 and game.villagers[1].data.life_hunger==45,"food consumed and hunger reduced")
	check(care.promises()[0].status=="fulfilled","promise fulfilled by real help")
	check(care.promise(0,"food").ok,"second promise")
	var trust: int = game.villagers[0].data.trust
	care.advance(life.state.now()+1441)
	check(game.villagers[0].data.trust<trust,"broken promise has consequence")
	trust = game.villagers[0].data.trust
	care.advance(life.state.now()+1442)
	check(game.villagers[0].data.trust==trust,"deadline penalty once")
	check(life.state.restore(life.state.snapshot()).is_empty(),"batch save valid")
	care.advance(life.state.now()+1443)
	check(game.villagers[0].data.trust==trust,"reload cannot repeat penalty")
	life.community.install("microphone")
	life.community.install("speaker")
	check(life.broadcast_equipment.set_enabled("speaker",false).ok,"speaker switch")
	check(not life.gatherings.broadcast("Ses testi.","speaker",50).ok,"off speaker cannot broadcast")
	life.broadcast_equipment.set_enabled("speaker",true)
	check(life.gatherings.broadcast("Ses testi.","speaker",50).ok,"on speaker works")
	life.requests.add_status(game.villagers[1].data,"illness",30,-1)
	check(not care.help(1,"health").ok,"medicine cannot be conjured")
	life.alchemy.learn_basics()
	game.omens.rules.set_amount("remedy.herbal_tea",1)
	check(care.promise(1,"health").ok and care.help(1,"health").ok,"real medicine fulfills care promise")
	check(life.alchemy.count("herbal_tea")==0 and int(game.villagers[1].data.life_statuses.illness.severity)==5,"medicine consumed and relief applied")
	life.faith_books.data().books["42"] = {"kind":"sacred","title":"Yolumuz","pages":["Birinci sayfa.","İkinci sayfa: komşunu gözet."],"rules":[],"contribution":{},"revision":1}
	game.cult_created = true
	chat.set_topic("own","42")
	check(chat.select_page(1).ok and chat.excerpt()=="İkinci sayfa: komşunu gözet.","select actual book page")
	check(not chat.select_page(2).ok,"page bounds")
	check(life.state.restore(life.state.snapshot()).is_empty() and int(chat.data().page)==1,"page preserved in save")
	var broken: Dictionary = life.state.snapshot()
	broken.community.conversation_care.promises[0].due = "invalid"
	check(not life.state.restore(broken).is_empty(),"malformed promise rejected")
	var meeting: Dictionary = life.state.data.meetings[life.community.data().broadcast.meeting]
	meeting.attendee_ids = [0]
	meeting.notified_ids = [0]
	chat.data().arrived["0"] = life.state.now()-31
	game.villagers[0].data.life_hunger = 90
	chat.evaluate_departures()
	check(0 in chat.data().left and 0 not in meeting.attendee_ids,"hungry listener chooses departure")
	check(chat.departure_guests().size()==1 and chat.departure_guests()[0].leaving_worship,"departure walks to door")
	game.v07_home.guest_positions["0"] = game.v07_home.ENTRY
	for step in range(30): chat.tick(0.1)
	chat.advance_departures()
	check(chat.departure_guests().is_empty(),"door reached releases visitor")
	check(life.broadcast_equipment.begin_move("speaker").ok,"owner can start visual placement")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	check(life.broadcast_equipment.input(escape) and life.broadcast_equipment.moving.is_empty(),"placement can be cancelled")
	var property: Dictionary = life.state.data.properties[life.home_id]
	property.broadcast_speaker = {"x":1100,"y":600}
	check(not life.broadcast_network.hears(game.villagers[1],property,"speaker",5),"speaker position affects indoor audibility")
	property.broadcast_speaker = {"x":680,"y":400}
	check(life.broadcast_network.hears(game.villagers[1],property,"speaker",5),"near speaker is audible")
	chat.end()
	check(not chat.summary().is_empty(),"summary retained")
	game.free()
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("ConversationBatchTest PASS")
	quit(0 if failures.is_empty() else 1)
