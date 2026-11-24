extends SceneTree
var errors=[]
func check(ok,message):
 if not ok:errors.append(message)
func _initialize():
 var path="res://experiments/street3d/building_geometry.gd"
 if not FileAccess.file_exists(path):
  check(false,"Rotated building/door collision helper missing")
 else:
  var geometry=load(path)
  for angle in [0,45,90,-90,180]:
   var door=Vector2(10,20)
   var shape=geometry.placement(door,8.0,5.0,float(angle))
   check((shape.center+shape.offset).distance_to(door)<.001,"Rotation detached doorway")
   check(not geometry.contains(shape,door),"Own building blocks doorway")
   check(geometry.contains(shape,shape.center),"Rotated building center is walkable")
   for corner in [Vector2(-4,-2.5),Vector2(4,-2.5),Vector2(4,2.5),Vector2(-4,2.5)]:
    var p=shape.center+corner.rotated(deg_to_rad(angle))
    check(shape.rect.grow(.001).has_point(p),"Footprint bounds lost a corner")
  var diagonal=geometry.placement(Vector2.ZERO,8.0,5.0,45.0)
  check(not geometry.contains(diagonal,diagonal.rect.position+Vector2(.01,.01)),"Diagonal empty corner blocks movement")
 print("BUILDING GEOMETRY: ",errors)
 quit(0 if errors.is_empty() else 1)
