extends RefCounted
## VIS-002: Independent non-colliding exterior details for every cottage variant.
const GOLD := Color("cfa76d")
const GLOW := Color("ffd089")
const INK := Color("1c2021")
const STONE := Color("847866")

static func underlay(canvas: CanvasItem) -> void:
	# Oval contact shadow connects a building to the road without geometry changes.
	var ellipse := PackedVector2Array()
	for i in range(25):
		var angle := TAU*float(i)/24.0
		ellipse.append(Vector2(cos(angle)*108.0,10.0+sin(angle)*19.0))
	canvas.draw_colored_polygon(ellipse,Color("090d1255"))

static func finish(canvas: CanvasItem, kind: String) -> void:
	# Roof edge trim and selective painterly wear; the existing shingles remain.
	for row in range(9):
		var roof_y := -131.0+float(row)*5.0
		var reach := 57.0+float(row)*3.6
		for column in range(11):
			var xx := -reach+float(column)*reach/5.0
			if xx > reach-3.0: continue
			var marker := Color("b8a27d33") if (column+row)%3==0 else Color("20292740")
			canvas.draw_line(Vector2(xx,roof_y),Vector2(xx+7.0,roof_y),marker,1.0)
	canvas.draw_line(Vector2(-94,-78),Vector2(96,-78),Color("ebc790a6"),2.0)
	canvas.draw_line(Vector2(-80,-5),Vector2(81,-5),Color("342e2ea3"),3.0)
	# Stone mortar and short horizontal cracks keep a weathered wall language.
	for row in range(5):
		for column in range(7):
			var xx := -73.0+float(column)*23.0+float((row*7+column*3)%4)
			var yy := -70.0+float(row)*11.0
			if absf(xx)<26 and yy>-55: continue
			canvas.draw_line(Vector2(xx,yy),Vector2(xx+11,yy),Color("3d37315c"),1.0)
	# Door lintel + detailed rim, without enlarging collision or hotspot.
	canvas.draw_line(Vector2(-25,-54),Vector2(24,-54),GOLD,2.0)
	canvas.draw_line(Vector2(-26,-56),Vector2(-26,-5),Color("3c332aff"),3.0)
	canvas.draw_line(Vector2(24,-56),Vector2(24,-5),Color("b38a5880"),2.0)
	for at in [Vector2(-73,-53),Vector2(63,-53)]:
		_lantern(canvas,at)
	# Architectural iconography only for ritual building classes.
	if kind in ["mescit","dergah","tekke"]:
		canvas.draw_circle(Vector2(0,-95),11,Color("22322c"))
		canvas.draw_arc(Vector2(0,-95),9,0.15,TAU-0.15,24,GOLD,2.5)
		canvas.draw_line(Vector2(0,-104),Vector2(0,-86),Color("e9c58d"),2.0)
		for side in [-1.0,1.0]:
			canvas.draw_line(Vector2(0,-92),Vector2(side*7,-98),GOLD,1.0)
	# A little ivy, procedural and repeatable.
	for side in [-1.0,1.0]:
		var x: float = float(side) * 90.0
		canvas.draw_line(Vector2(x,-10),Vector2(x+side*4,-47),Color("354b35"),3.0)
		for i in range(4):
			var pos := Vector2(x+side*float((i*7)%11),-15-float(i)*9)
			canvas.draw_colored_polygon(PackedVector2Array([pos,pos+Vector2(side*10,-4),pos+Vector2(side*3,-10)]),Color("617349") if i%2==0 else Color("3e5c46"))

static func _lantern(canvas: CanvasItem, at: Vector2) -> void:
	canvas.draw_rect(Rect2(at+Vector2(-8,-3),Vector2(17,25)),Color("282625"))
	canvas.draw_rect(Rect2(at+Vector2(-4,0),Vector2(9,16)),Color("e5a95b"))
	canvas.draw_rect(Rect2(at+Vector2(-2,3),Vector2(5,11)),GLOW)
	canvas.draw_line(at+Vector2(0,-8),at+Vector2(0,-2),GOLD,2.0)
	canvas.draw_line(at+Vector2(-6,20),at+Vector2(7,20),Color("b8a173"),2.0)
	for ring in range(5,0,-1):
		canvas.draw_circle(at+Vector2(0,8),float(ring)*8.0,Color(1.0,0.62,0.22,0.008))
