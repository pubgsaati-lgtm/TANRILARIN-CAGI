extends Node2D
## Pixel robe / turban overlay for founder and followers.
var style_index: int = 0
const ROBES := [Color("7e776c"),Color("e2dcc7"),Color("242531"),
	Color("823d43"),Color("c6a45e"),Color("473858")]

func set_style(index: int) -> void:
	style_index = clampi(index,0,ROBES.size()-1)
	queue_redraw()

func _draw() -> void:
	paint(self,Vector2.ZERO,style_index)

static func paint(canvas: CanvasItem, at: Vector2, style_index: int) -> void:
	canvas.draw_set_transform(at)
	var robe: Color = ROBES[style_index]
	var shadow: Color = robe.darkened(0.24)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(-10,-27),Vector2(10,-27),Vector2(15,-4),
		Vector2(-15,-4)]),shadow)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(-7,-29),Vector2(7,-29),Vector2(12,-8),
		Vector2(-12,-8)]),robe)
	canvas.draw_rect(Rect2(-9,-51,18,6),Color("ddd0b0") if style_index == 4 else robe.lightened(0.19))
	canvas.draw_rect(Rect2(-8,-45,16,3),Color("c4b08e"))
	canvas.draw_set_transform(Vector2.ZERO)
