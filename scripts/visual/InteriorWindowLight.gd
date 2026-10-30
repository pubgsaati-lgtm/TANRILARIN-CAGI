extends RefCounted
## Window glass and floor shafts share the indoor clock and weather.
static func draw(canvas: CanvasItem, minute: float, rain: float) -> void:
	var daylight: float = maxf(0.0,sin((fposmod(minute,1440.0)-360.0)/720.0*PI))
	var strength: float = (0.045+daylight*0.13)*(1.0-clampf(rain,0,1)*0.7)
	var tint := Color("a7c8f3").lerp(Color("ffe4a0"),daylight)
	var drift: float = lerpf(145.0,-90.0,clampf((minute-360.0)/720.0,0,1))
	for x in [430.0,720.0]:
		canvas.draw_rect(Rect2(x+7,101,58,47),Color(tint,strength*1.5))
		var start := Vector2(x+5,161)
		for strip in range(4):
			var left: float = strip*16.0
			var points := PackedVector2Array([start+Vector2(left,0),start+Vector2(left+11,0),start+Vector2(left+23+drift,205),start+Vector2(left+drift,205)])
			canvas.draw_colored_polygon(points,Color(tint,strength))
