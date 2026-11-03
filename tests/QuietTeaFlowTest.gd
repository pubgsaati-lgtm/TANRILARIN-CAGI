extends SceneTree
func _initialize(): call_deferred("run")
func run():
 var game=load("res://scripts/Game.gd").new()
 root.add_child(game)
 await process_frame
 game.set_process(false)
 game.voice_enabled=false
 assert(load("res://tools/ConversationPlaytest.gd").prepare(game))
 var life=game.life
 var chat=life.conversation
 chat.social.reset()
 chat.data().log=[]
 chat.data().serial=0
 chat.data().present=[]
 chat.speech_seconds=0
 chat.tick(5.1)
 assert(chat.social.queue.is_empty() and chat.social.speaking==-1,"arrivals cannot start NPC dialogue")
 assert(chat.waiting().is_empty(),"no player speech means no question queue")
 for line in chat.data().log: assert(line.who=="Sohbet","only arrival status is allowed")
 var work=load("res://scripts/life/StudioWorkpoints.gd")
 var table={}
 for item in game.v07_home.furniture:
  if str(item.get("asset","")).ends_with("/tea_service_table.png"): table=item; break
 if table.is_empty():
  table=game.v07_home.furniture[0].duplicate(true)
  table.asset="res://assets/packs/lodge-tea/tea_service_table.png"
  game.v07_home.furniture.append(table)
 var stages=work.stages(game.v07_home,"tea",Vector2(500,500))
 var rect=game.v07_home._item_rect(table)
 assert(stages.size()==3)
 for stage in stages: assert(Vector2(stage.x,stage.y).is_equal_approx(work.tea_approach(game.v07_home,rect)),"tea work stays at sideboard")
 game.free()
 print("QuietTeaFlowTest PASS")
 quit()
