extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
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
 room.actor_position=Vector2(640,450)
 room.actor_visual=room.actor_position
 room.move_actor(Vector2(1,-1),0.1)
 var ok: bool=room.actor_visual.is_equal_approx(room.actor_position)
 print("Immediate interior visual: ",ok)
 var motion=load("res://scripts/visual/FounderAnimation.gd").new()
 motion.travel(0.1,Vector2(10,0),84)
 var phase: float=motion.elapsed
 motion.travel(0.01,Vector2.ZERO,84)
 motion.travel(0.1,Vector2(1,0),84)
 ok=ok and motion.elapsed>phase
 print("Step phase survives brief stop: ",motion.elapsed>phase)
 for child in game.player.get_children():
  if child is Camera2D: ok=ok and not child.position_smoothing_enabled
 game.free()
 if ok: print("FounderControlFeelTest PASS")
 quit(0 if ok else 1)
