extends SceneTree
var failures=[]
func check(ok: bool, message: String):
 if not ok: failures.append(message)
func _initialize(): call_deferred("run")
func run():
 var game=load("res://scripts/Game.gd").new()
 root.add_child(game)
 await process_frame
 game.set_process(false)
 game.voice_enabled=false
 game.coins=200
 game._v07_action("home_buy",{})
 game._v07_enter_home()
 var life=game.life
 var chat=life.conversation
 var care=life.conversation_care
 var person=game.villagers[0]
 person.data.money=0
 person.data.life_statuses={}
 person.data.life_hunger=0
 life.state.data.known_people[str(person.data.uid)]=true
 game.v07_home.guest_frame=[{"id":0,"x":640,"y":400}]
 game.v07_home.guest_positions={"0":Vector2(640,400)}
 game.v07_home.actor_position=Vector2(640,420)
 chat.start()
 chat.set_topic("aid")
 chat.data().serial=1
 check(chat.give_floor(0).ok,"speaker selected")
 check(chat.answer(0).ok and not chat.data().pending.is_empty(),"answer leads to actual aid")
 var trust=person.data.trust
 check(not chat.answer(0).ok and person.data.trust==trust,"no repeat answer rewards")
 check(care.details(0).is_empty(),"private amounts hidden before disclosure")
 life.state.data.properties[life.home_id].building_kind="dergah"
 person.data.trust=20
 check(not care.disclose(0,"money").ok and care.details(0).is_empty(),"cautious guest does not disclose in public")
 check(0 in life.lodge.private_offers,"private meeting offered")
 check(life.lodge.accept_private(0).ok,"private meeting accepted")
 check(not chat.data().pending.is_empty(),"need turn survives private transition")
 check(care.disclose(0,"money").ok,"private visitor can share need")
 person.data.trust=60
 check(care.disclose(0,"money").ok,"visitor shares selected need")
 check(care.details(0).contains("altın"),"shared real need displayed")
 var before=game.coins
 check(care.help(0,"money",3).ok,"chosen amount transferred")
 check(game.coins==before-3 and person.data.money==3,"balanced money transfer")
 check(care.recall(person.data).contains("3 altın"),"actual transfer remembered")
 before=game.coins
 check(not care.help(0,"money",0).ok and game.coins==before,"invalid amount rejected")
 check(care.promise(0,"money",5,12).ok,"deadline promise created")
 check(care.help(0,"money",2).ok and care.promises()[0].status=="pending","partial support does not fulfill whole promise")
 check(care.promises()[0].delivered==2,"partial amount tracked")
 check(life.state.restore(life.state.snapshot()).is_empty(),"partial progress saves")
 check(care.help(0,"money",3).ok and care.promises()[0].status=="fulfilled","remaining amount fulfills promise")
 check(life.state.restore(life.state.snapshot()).is_empty(),"chain saves safely")
 check(care.promises()[0].status=="fulfilled","fulfilled receipt survives reload")
 var broken=life.state.snapshot()
 broken.community.conversation_care.promises[0].delivered=99999
 check(not life.state.restore(broken).is_empty(),"invalid amount progress rejected")
 check(not care.promise(0,"money",-1,24).ok,"negative promise rejected")
 check(not care.promise(0,"money",3,0).ok,"zero deadline rejected")
 game.free()
 for failure in failures: push_error(failure)
 if failures.is_empty(): print("ConversationCareChainTest PASS")
 quit(0 if failures.is_empty() else 1)
