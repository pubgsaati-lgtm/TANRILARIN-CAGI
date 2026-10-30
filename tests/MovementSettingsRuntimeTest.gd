extends SceneTree
func _initialize() -> void: call_deferred("run")
func write_speed(value) -> void:
 var file=FileAccess.open("user://speed-test.json",FileAccess.WRITE)
 file.store_string(JSON.stringify({"schema_version":1,"walk_multiplier":value}))
 file.close()
func run() -> void:
 var gait=load("res://scripts/visual/CharacterGait.gd")
 gait.settings_path="user://speed-test.json"
 write_speed(1.0)
 gait.next_settings_read=0
 assert(gait.multiplier()==1.0)
 write_speed(2.0)
 await create_timer(0.6).timeout
 assert(gait.multiplier()==2.0,"running game reloads saved speed")
 write_speed(99)
 assert(gait.read_multiplier(gait.settings_path)==1.0)
 var game=load("res://scripts/Game.gd").new()
 root.add_child(game)
 await process_frame
 game.set_process(false)
 game.coins=100
 game._v07_action("home_buy",{})
 game._v07_enter_home()
 var room=game.v07_home
 room.set_process(false)
 room.configure([],false)
 game.life.close()
 var distances=[]
 for speed in [1.0,2.0]:
  write_speed(speed);gait.next_settings_read=0
  room.actor_position=Vector2(640,560)
  room.move_actor(Vector2.RIGHT,0.1)
  distances.append(room.actor_position.x-640)
 print("MOVEMENT DISTANCES ",distances)
 assert(distances[0]>0 and absf(distances[1]-distances[0]*2)<0.001,"slider doubles actual movement, not just animation")
 game.free()
 print("MovementSettingsRuntimeTest PASS")
 quit()
