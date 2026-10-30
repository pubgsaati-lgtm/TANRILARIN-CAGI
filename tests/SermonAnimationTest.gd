extends SceneTree
func _initialize() -> void:
 var founder=load("res://scripts/visual/FounderAnimation.gd").new()
 founder.sit(true)
 founder.step(0.1,false,true)
 if founder.clip!="floor_talk":
  print("FAIL: floor speech must retain seated legs and animate upper body");quit(1);return
 var shared=load("res://scripts/visual/SharedCharacterAnimation.gd").new()
 shared.actor="founder"
 shared.update({},0.1,Vector2.ZERO,true,true,true)
 assert(shared.clip=="floor_talk")
 shared.react("nod")
 shared.update({},0.1,Vector2.ZERO,false,true,true)
 assert(shared.clip=="floor_nod")
 shared.update({},10.0,Vector2.ZERO,false,true,true)
 assert(shared.clip=="floor_idle","reaction finishes")
 shared.react("clap")
 shared.update({},0.1,Vector2.ZERO,false,true,true)
 assert(shared.clip=="floor_idle","standing applause cannot replace seated legs")
 shared.update({},0.1,Vector2.ONE,false)
 assert(shared.clip=="walk","movement wins over reaction")
 var action=load("res://scripts/life/ActionVisual.gd")
 for t in [0.0,5.0,15.0,40.0,80.0]:
  assert(action.prayer_posture(t).kneeling,"prayer stays kneeling")
 shared.clip="kneel_pray"
 shared.elapsed=4.0
 var hold_frame=shared.frame_index()
 shared.elapsed=8.0
 assert(shared.frame_index()==hold_frame,"prayer holds pose without slowing hands")
 shared.actor_for({})
 for model in load("res://scripts/visual/SharedCharacterAnimation.gd").actors:
  for clip in ["floor_talk","floor_nod","chair_nod","kneel_pray","clap","nod","talk_calm","chair_talk_alt"]:
   assert(not shared.info(model,clip).is_empty(),model+":"+clip)
 print("SermonAnimationTest PASS")
 quit()
