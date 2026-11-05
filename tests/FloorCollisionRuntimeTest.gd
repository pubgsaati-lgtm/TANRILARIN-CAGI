extends SceneTree
func _initialize(): call_deferred("run")
func run():
 var game = load("res://scripts/Game.gd").new()
 root.add_child(game)
 await process_frame
 game.set_process(false)
 var home = game.v07_home
 var plans = preload("res://scripts/life/FloorplanRooms.gd")
 plans.catalog()
 plans.cached["collision_test"] = {"floors":[{"walls":[],"rooms":[]},{"walls":[],"rooms":[]}]}
 plans.override_read = Time.get_ticks_msec()+60000
 plans.plan_overrides = {}
 home.floorplan_id = "collision_test"
 home.furniture.clear()
 var key = str(game.life.home_id)
 game.life.interiors.collision_paths = {key:[{"id":"ground","width":4,"points":[[620,400],[660,400]]}],key+".floor_1":[{"id":"upper","width":4,"points":[[620,450],[660,450]]}]}
 home.current_floor=0
 assert(not home.walkable(Vector2(640,400)))
 assert(home.walkable(Vector2(640,450)))
 home.current_floor=1
 assert(home.walkable(Vector2(640,400)))
 assert(not home.walkable(Vector2(640,450)))
 for i in range(1,6):
  var floor = plans.catalog()["anatolian_%d" % i].floors[1]
  if floor.stairs[0].get("baked",false): assert(plans.stair_cutouts(floor)[0].encloses(plans.area(floor.stairs[0].rect)))
 print("FloorCollisionRuntimeTest PASS: both floors isolated; authored floors respect strokes; stairs protected")
 game.free()
 quit(0)
