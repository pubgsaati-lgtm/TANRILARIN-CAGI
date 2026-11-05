extends SceneTree
func _initialize(): call_deferred("run")
func run():
 var game=load("res://scripts/Game.gd").new()
 root.add_child(game)
 await process_frame
 game.set_process(false)
 game.life.set_process(false)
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
 if not plans.stair_cutouts(plans.floor_data(home))[0].has_point(Vector2(580,400)): errors.append("stairs covered by custom floor")
 for x in range(840,1001,4):
  if not home.walkable(Vector2(x,395)): errors.append(x)
 for point in [Vector2(1000,458),Vector2(1075,395),Vector2(1000,340)]:
  if home.walkable(point): errors.append("unguarded edge: "+str(point))
 if not home.walkable(Vector2(580,337)): errors.append("stair landing blocked")
 if not errors.is_empty():
  push_error("Balcony connection blocked at "+str(errors))
  game.free()
  quit(1)
  return
 home.actor_position=Vector2(580,337)
 if not plans.interact(home) or home.current_floor!=0:
  push_error("North stair entry did not descend")
  game.free()
  quit(1)
  return
 print("BalconyConnectionTest PASS: open balcony passage, three guarded exterior edges and accessible north stair landing")
 game.free()
 quit(0)
