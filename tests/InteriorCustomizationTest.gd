extends SceneTree
func _initialize():
 var plans=preload("res://scripts/life/FloorplanRooms.gd")
 var property={"layout":[]}
 assert(plans.install(property,"anatolian_2"))
 assert(property.floor_layouts["0"].is_empty() and property.floor_layouts["1"].is_empty())
 property.floor_layouts["0"].append({"custom":"keep"})
 assert(not plans.install(property,"anatolian_1"))
 assert(property.floor_layouts["0"][0].custom=="keep")
 plans.room_objects={"test":[{"id":"stairs","behavior":"stair","x":400,"y":350,"width":100,"height":80,"target_floor":1}]}
 var floor=plans.customize_stairs(plans.catalog().anatolian_2.floors[0],"test")
 assert(floor.stairs.size()==1 and floor.stairs[0].rect==[350.0,310.0,100.0,80.0])
 assert(floor.stairs[0].target==1)
 var effects=preload("res://scripts/life/InteriorEffects.gd")
 assert(effects.valid({"kind":"light","enabled":true,"x":0,"y":0,"scale":1,"intensity":3}))
 assert(not effects.valid({"kind":"light","enabled":true,"x":0,"y":0,"scale":1,"intensity":9}))
 assert(plans.catalog().anatolian_2.floors[1].passages.is_empty())
 assert(preload("res://tools/LodgeTestControls.gd").read_settings().visitors==0)
 print("InteriorCustomizationTest PASS: empty new homes, saved furniture kept, movable stairs, intensity, zero visitors, walk-through balcony")
 quit(0)
