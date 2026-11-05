extends SceneTree
func _initialize(): call_deferred("run")
func run():
 var game=load("res://scripts/Game.gd").new()
 root.add_child(game)
 await process_frame
 game.set_process(false)
 var home=game.v07_home
 var plans=preload("res://scripts/life/FloorplanRooms.gd")
 var id="karakuyu.balcony_path_test"
 game.life.home_id=id
 game.life.state.data.properties[id]={"layout":[],"owners":[-1]}
 plans.install(game.life.state.data.properties[id],"anatolian_1")
 plans.override_read=Time.get_ticks_msec()+60000
 plans.plan_overrides={}
 plans.room_objects={}
 home.configure([],false)
 home.current_floor=1
 var errors=[]
 for x in range(840,1001,4):
  if not home.walkable(Vector2(x,395)): errors.append(x)
 if not errors.is_empty():
  push_error("Balcony connection blocked at "+str(errors))
  game.free()
  quit(1)
  return
 print("BalconyConnectionTest PASS: same-level continuous walking route from room to balcony")
 game.free()
 quit(0)
