extends SceneTree
func _initialize() -> void:
 var library=load("res://scripts/visual/SharedCharacterAnimation.gd")
 var profile={"uid":"karakuyu:4","age":35,"gender":"male","job":"Çiftçi"}
 if library.actor_for(profile)!="qoy5":
  print("Qoy5 identity binding missing");quit(1);return
 assert(library.actor_for({"uid":"karakuyu:3","age":30,"gender":"female"})=="","other women preserved")
 assert(library.actor_for({"uid":"karakuyu:1","gender":"female"})=="qoy4","Leyla preserved")
 assert(library.actor_for({"animation_actor":"qoy5"})=="qoy5")
 for clip in ["walk","floor_idle","chair_idle","talk","injured_walk"]:
  assert(not library.info("qoy5",clip).is_empty())
 assert(load("res://scripts/CharacterVisual.gd").texture(profile)!=null)
 assert(load("res://scripts/CharacterVisual.gd").seated_texture(profile)!=null)
 assert(not load("res://scripts/WorkAnimation.gd").available(profile),"work must not replace model with old painted farmer")
 print("Qoy5CharacterTest PASS")
 quit()
