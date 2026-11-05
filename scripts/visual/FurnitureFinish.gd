extends RefCounted
static func tint(home) -> Color:
	if home.life==null: return Color.WHITE
	# Night-painted shells need matching furniture; legacy rooms already have a strong veil.
	var style: Dictionary=preload("res://scripts/life/FloorplanRooms.gd").floor_data(home).get("presentation",{})
	if not style.has("night_backplate"): return Color(0.96,0.94,0.91)
	var sun: float=preload("res://scripts/life/FloorplanRooms.gd").daylight(float(home.life.game.minute))
	return Color(0.56,0.61,0.72).lerp(Color(0.97,0.95,0.92),sun)
static func shadow(canvas: CanvasItem,item: Dictionary) -> void:
	if str(item.get("layer","object"))!="object": return
	if item.get("behavior","") in ["standing","stair","light_switch"]: return
	var w: float=float(item.width)*0.38
	var h: float=clampf(float(item.height)*0.055,2.0,7.0)
	for pass_index in range(3):
		var points:=PackedVector2Array()
		var scale: float=1.0-float(pass_index)*0.17
		for i in range(24):
			var angle: float=TAU*float(i)/24.0
			points.append(Vector2(cos(angle)*w*scale,float(item.height)*0.40+sin(angle)*h*scale))
		canvas.draw_colored_polygon(points,Color(0.08,0.045,0.025,0.07))
