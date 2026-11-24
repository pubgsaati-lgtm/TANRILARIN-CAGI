extends RefCounted
# 2D map angles are clockwise; the corresponding Godot Y rotation is negative.
static func placement(door: Vector2,width: float,depth: float,degrees: float) -> Dictionary:
 var angle=deg_to_rad(degrees)
 var half=Vector2(width,depth)*.5
 var offset=Vector2(0,half.y+.85).rotated(angle)
 var center=door-offset
 var extent=Vector2(absf(cos(angle))*half.x+absf(sin(angle))*half.y,absf(sin(angle))*half.x+absf(cos(angle))*half.y)
 return {"center":center,"offset":offset,"half":half,"angle":angle,"rect":Rect2(center-extent,extent*2)}
static func contains(shape: Dictionary,point: Vector2,margin: float=.15) -> bool:
 var local=(point-Vector2(shape.center)).rotated(-float(shape.angle))
 var half=Vector2(shape.half)+Vector2.ONE*margin
 return absf(local.x)<=half.x and absf(local.y)<=half.y
