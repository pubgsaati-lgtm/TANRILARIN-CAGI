extends SceneTree
var failures: Array[String]=[]
func check(value: bool, message: String) -> void:
 if not value: failures.append(message)
func _initialize() -> void: call_deferred("run")
func run() -> void:
 var shared=load("res://scripts/visual/SharedCharacterAnimation.gd")
 var founder=load("res://scripts/visual/FounderAnimation.gd")
 var a=shared.new()
 if not a.has_method("social_pose"):
  push_error("Missing seated social pose selection");quit(1);return
 check(a.social_pose("read",true,true)=="floor_read","floor reading")
 check(a.social_pose("listen",true,false)=="chair_listen","chair listening")
 check(a.social_pose("read",false,false)=="read","standing reading")
 a.actor="founder"
 a.update({},.1,Vector2.ZERO,false,true,true,true)
 check(a.clip=="floor_listen","listener keeps floor posture")
 a.react("drink")
 check(a.clip=="floor_drink","drink keeps floor posture")
 a.update({},.1,Vector2.ZERO,false,true,true,true)
 check(a.clip=="floor_drink","listening does not interrupt drink")
 a.update({},.1,Vector2(2,0),false,false,false,true)
 check(a.clip=="walk","walking cancels reaction and listening")
 a.update({},.1,Vector2.ZERO,true,true,true,true)
 check(a.clip=="floor_talk","speech overrides listener")
 var f=founder.new();f.sit(true);f.step(.1,false,false,true)
 check(f.clip=="floor_read","player reads on floor")
 f.step(.1,false,false,false)
 check(f.clip=="floor_idle","closing book restores idle")
 if not f.has_method("react"):
  push_error("Missing player drink reaction");quit(1);return
 f.react("drink");f.step(.1,false)
 check(f.clip=="floor_drink","player seated drink survives idle update")
 f.stand();f.travel(.1,Vector2(2,0),29.59)
 check(f.clip=="walk","standing and moving cancels player drink")
 if not failures.is_empty():
  for message in failures:push_error(message)
  quit(1);return
 print("SocialAnimationTest PASS");quit()
