extends SceneTree
func _initialize():
 var plans = preload("res://scripts/life/FloorplanRooms.gd")
 plans.override_read = Time.get_ticks_msec()+60000
 plans.plan_overrides = {"house":{"plan":"anatolian_1","floor":0},"house.floor_1":{"plan":"anatolian_5","floor":1}}
 assert(plans.selected_plan("house")==plans.catalog().anatolian_1.floors[0])
 assert(plans.selected_plan("house.floor_1")==plans.catalog().anatolian_5.floors[1])
 assert(plans.selected_plan("other").is_empty())
 plans.plan_overrides.house.floor = 90
 assert(plans.selected_plan("house").is_empty())
 print("FloorPlanOverrideTest PASS")
 quit(0)
