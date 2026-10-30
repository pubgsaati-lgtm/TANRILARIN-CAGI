extends SceneTree
func _initialize() -> void:
 var seats=load("res://scripts/life/FurnitureSeats.gd")
 var items=[{"type":7,"x":30,"y":40,"lamp_on":true,"effect":{"enabled":true},"seatable":true}]
 var before=seats.layout_signature(items)
 items[0].lamp_on=false
 assert(seats.layout_signature(items)==before,"lamp toggles must not discard seating/routes")
 items[0].x+=20
 assert(seats.layout_signature(items)!=before,"moving furniture must invalidate routes")
 var player=load("res://scripts/Player.gd").new()
 player.speak(2.0)
 player.advance_animation(0.1,Vector2.ZERO)
 assert(player.founder_animation.clip=="talk_calm","legacy sermon starts full body speech")
 player.advance_animation(0.1,Vector2.RIGHT)
 assert(player.founder_animation.clip=="walk","walking takes precedence")
 player.advance_animation(3.0,Vector2.ZERO)
 assert(player.founder_animation.clip=="idle","speech finishes")
 player.free()
 var gait=load("res://scripts/visual/CharacterGait.gd")
 assert(gait.stride("walk",Vector2.RIGHT)<40.0,"normal step must match rendered feet")
 assert(gait.stride("walk",Vector2.UP)<gait.stride("walk",Vector2.RIGHT))
 var shared=load("res://scripts/visual/SharedCharacterAnimation.gd").new()
 shared.actor="founder"
 shared.update({},0.1,Vector2(10,0),false)
 var phase=shared.elapsed
 shared.elapsed=0
 for i in 10: shared.update({},0.01,Vector2(1,0),false)
 assert(is_equal_approx(phase,shared.elapsed),"distance cadence independent of frame rate")
 print("PresentationRegressionTest PASS")
 quit()
