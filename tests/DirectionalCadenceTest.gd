extends SceneTree
func _initialize() -> void:
 var gait=load("res://scripts/visual/CharacterGait.gd")
 for clip in ["walk","elder_walk","injured_walk","sad_walk","carry_walk"]:
  var reference=gait.stride(clip,Vector2.RIGHT)
  for direction in [Vector2.LEFT,Vector2.UP,Vector2.DOWN,Vector2(1,1).normalized(),Vector2(-1,-1).normalized()]:
   if not is_equal_approx(reference,gait.stride(clip,direction)):
    printerr("Directional cadence mismatch: ",clip," ",direction)
    quit(1)
    return
 print("DirectionalCadenceTest PASS")
 quit(0)
