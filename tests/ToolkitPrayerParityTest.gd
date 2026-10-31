extends SceneTree
var failures: Array[String]=[]
func check(value: bool, message: String) -> void:
 if not value: failures.append(message)
func _initialize() -> void: call_deferred("run")
func run() -> void:
 var gait=load("res://scripts/visual/CharacterGait.gd")
 for direction in [Vector2.UP,Vector2(1,1),Vector2(-1,-1),Vector2.LEFT]:
  check(is_equal_approx(gait.pace("walk",direction),gait.pace("walk",Vector2.RIGHT)),"same speed in every direction")
 var game=load("res://scripts/Game.gd").new()
 root.add_child(game)
 await process_frame
 game.set_process(false);game.voice_enabled=false
 game.coins=500;game._v07_action("home_buy",{});game._v07_enter_home()
 var life=game.life
 var room=game.v07_home
 life.state.data.properties[life.home_id].building_kind="mescit"
 life.state.data.properties[life.home_id].public_access=true
 var mat={"id":"authored_mat","studio_id":"authored_mat","type":7,"asset":"res://assets/objects/saf_halisi_uzun.png","seatable":true,"layer":"floor","x":640.0,"y":400.0}
 life.interiors.rooms[life.home_id]=[mat]
 room.furniture.clear();room.furniture.append(mat)
 room.furniture.append({"studio_id":"public_prayer_mat_0","type":7,"asset":"res://assets/packs/dergah-kit/prayer_mat.png","x":400.0,"y":450.0})
 life.personal_prayer.ensure_public_mats(room)
 check(room.furniture.size()==1 and room.furniture[0].studio_id=="authored_mat","authored layout removes only generated mats")
 check(life.personal_prayer.is_mat(mat),"row prayer rug recognized")
 mat.asset="res://assets/custom_arbitrary_name.png"
 check(life.personal_prayer.is_mat(mat),"authored floor prayer seat works without filename guessing")
 check(room.has_method("_founder_praying"),"prayer pose selection exists")
 if room.has_method("_founder_praying"):
  room.seated=true;room.founder_animation.sit(true)
  check(room._founder_praying(),"player kneels on mosque floor seat")
  room.founder_animation.sit(false)
  check(not room._founder_praying(),"chair remains a chair")
  room.founder_animation.sit(true)
  life.state.data.properties[life.home_id].building_kind="dergah"
  check(not room._founder_praying(),"lodge conversation keeps cross-legged pose")
  var guest={"id":0,"x":640,"y":400,"worship_seated":true}
  check(room._guest_praying(guest,Vector2(640,400)),"congregation kneels while waiting")
  check(not room._guest_praying(guest,Vector2(640,500)),"walk to place before kneeling")
 game.free()
 for message in failures: push_error(message)
 if failures.is_empty(): print("ToolkitPrayerParityTest PASS")
 quit(0 if failures.is_empty() else 1)
