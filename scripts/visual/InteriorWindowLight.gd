extends RefCounted
static func valid(rooms: Variant) -> bool:
	if not rooms is Dictionary or rooms.size()>100: return false
	for key in rooms:
		if not rooms[key] is Array or rooms[key].size()>8: return false
		var seen: Array = []
		for v in rooms[key]:
			if not v is Dictionary or not v.get("id") is String or v.id in seen: return false
			seen.append(v.id)
			for field in ["enabled","day","night"]:
				if not v.get(field) is bool: return false
			for field in ["color","night_color"]:
				if not v.get(field) is String or not Color.html_is_valid(v[field]): return false
			for spec in [["x",120,1160],["y",55,620],["width",8,300],["length",10,600],["angle",-180,180],["strength",0,1]]:
				var n = v.get(spec[0])
				if not (n is int or n is float) or not is_finite(n) or n<spec[1] or n>spec[2]: return false
	return true
static func draw(canvas: CanvasItem, minute: float, rain: float) -> void:
	if canvas.life==null: return
	var lights: Array = canvas.life.interiors.window_lights.get(canvas.life.home_id,[])
	var night: bool = minute<360 or minute>=1080
	for v in lights:
		if not v.enabled or not v.get("night" if night else "day",true): continue
		var color := Color(v.night_color if night else v.color)
		color.a = float(v.strength)*(0.35 if night else 1.0)*(1.0-clampf(rain,0,1)*0.7)
		var angle: float = deg_to_rad(float(v.angle))
		for strip in range(4):
			var left: float = (float(strip)/4.0-0.5)*float(v.width)
			var right: float = left+float(v.width)*0.17
			var points := PackedVector2Array()
			for p in [Vector2(left,0),Vector2(right,0),Vector2(right*1.5,v.length),Vector2(left*1.5,v.length)]: points.append(Vector2(v.x,v.y)+p.rotated(angle))
			canvas.draw_colored_polygon(points,color)
