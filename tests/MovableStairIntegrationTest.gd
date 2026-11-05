extends SceneTree
func _initialize(): call_deferred("run")
func run():
 var game=load("res://scripts/Game.gd").new()
 root.add_child(game)
 await process_frame
 game.set_process(false)
 var home=game.v07_home
 var life=game.life
 var plans=preload("res://scripts/life/FloorplanRooms.gd")
 var id="karakuyu.customization_test"
 life.home_id=id
 life.state.data.properties[id]={"layout":[],"owners":[-1],"name":"Test"}
 plans.install(life.state.data.properties[id],"anatolian_2")
 plans.override_read=Time.get_ticks_msec()+60000
 plans.plan_overrides={}
 plans.room_objects={id:[{"id":"up","behavior":"stair","x":700,"y":400,"width":100,"height":60,"target_floor":1}],id+".floor_1":[{"id":"down","behavior":"stair","x":700,"y":400,"width":100,"height":60,"target_floor":0}]}
 home.configure([],false)
 home.actor_position=Vector2(700,400)
 assert(plans.interact(home) and home.current_floor==1)
 assert(home.furniture.is_empty())
 home.actor_position=Vector2(700,400)
 assert(plans.interact(home) and home.current_floor==0)
 print("MovableStairIntegrationTest PASS: custom stairs ascend and descend; empty furniture preserved")
 game.free()
 quit(0)
