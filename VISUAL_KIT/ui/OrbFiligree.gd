extends Control
func _ready() -> void:
 mouse_filter = Control.MOUSE_FILTER_IGNORE
 resized.connect(queue_redraw)
func _draw() -> void:
 var center: Vector2 = size*0.5
 var radius: float = minf(size.x,size.y)*0.48
 var gold: Color = Color("ba9b5d")
 draw_arc(center,radius,0,TAU,96,gold,1.5,true)
 draw_arc(center,radius-5,0,TAU,96,Color("6b5837"),1,true)
 for i: int in range(8):
  var angle: float = float(i)*TAU/8.0
  var direction: Vector2 = Vector2(cos(angle),sin(angle))
  var tangent: Vector2 = Vector2(-direction.y,direction.x)
  var tip: Vector2 = center+direction*(radius+5)
  var base: Vector2 = center+direction*(radius-4)
  draw_colored_polygon(PackedVector2Array([tip,base+tangent*3,base-tangent*3]),gold)
 draw_line(center+Vector2(-radius-9,0),center+Vector2(-radius+4,0),gold,2,true)
 draw_line(center+Vector2(radius-4,0),center+Vector2(radius+9,0),gold,2,true)
