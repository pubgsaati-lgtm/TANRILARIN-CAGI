extends RefCounted
## VIS-001: Presentation-only pass for the existing walkable interiors.
## Deliberately does not change furniture hitboxes, NPC positions or saves.
const INK := Color("14191e")
const BROWN := Color("332721")
const GOLD := Color("c8a16c")
const WARM := Color("ffcb78")
const MUTED := Color("857354")

static func backdrop(canvas: CanvasItem, area: Rect2, kind: String, seconds: float) -> void:
	# Small deterministic floor details: no random value in _draw.
	for row in range(9):
		for column in range(17):
			var x := area.position.x+24+float(column)*55.0+float((row*13+column*3)%17)
			var y := area.position.y+84+float(row)*51.0+float((column*7)%11)
			if x >= area.end.x-24 or y >= area.end.y-18: continue
			var dark := ((column*17+row*11)%5)==0
			canvas.draw_line(Vector2(x,y),Vector2(x+18+float((row+column)%11),y),Color("261e193c") if dark else Color("d3a77119"),1.0)
			if (row+column)%3==0: canvas.draw_rect(Rect2(x+3,y+6,2,2),Color("120f101f"))
	# Wall-to-floor contact band and carved oak skirting.
	canvas.draw_rect(Rect2(area.position.x+5,area.position.y+60,area.size.x-10,18),Color("17131579"))
	canvas.draw_line(Vector2(area.position.x+12,area.position.y+67),Vector2(area.end.x-12,area.position.y+67),Color("b08a5557"),2.0)
	for x in range(int(area.position.x+20),int(area.end.x-10),32):
		canvas.draw_rect(Rect2(float(x),area.position.y+66,3,5),Color("3023199a"))
	# Raised leader stage. Decor only; existing seating controls still own positions.
	if kind in ["mescit","dergah","tekke"]:
		var dais := PackedVector2Array([Vector2(522,203),Vector2(757,203),Vector2(796,247),Vector2(485,247)])
		canvas.draw_colored_polygon(dais,Color("38251f"))
		canvas.draw_line(Vector2(491,248),Vector2(792,248),Color("c09760"),4.0)
		canvas.draw_line(Vector2(505,252),Vector2(781,252),Color("1b1515"),3.0)
		for i in range(11):
			var x := 525+float(i)*22.0
			canvas.draw_line(Vector2(x,228),Vector2(x+4,240),Color("ad7a5655"),1.0)
	# Central hand-woven carpet, subtle enough to retain placed furniture art.
	if kind in ["mescit","dergah","tekke"]:
		_carpet(canvas,Rect2(493,328,294,188))
	# Tapestry, panel trim and a central emblem.
	_banner(canvas,Vector2(645,128),kind)
	for x in [215.0,1065.0]:
		_carving(canvas,Vector2(x,149))
	for pos in [Vector2(407,190),Vector2(875,190),Vector2(220,366),Vector2(1060,370)]:
		_wall_candle(canvas,pos,seconds)
	# Full material palette and focal luminance balanced for legibility.
	canvas.draw_line(Vector2(175,113),Vector2(1103,113),Color("d5a66b67"),2.0)

static func _carpet(canvas: CanvasItem, box: Rect2) -> void:
	canvas.draw_rect(box.grow(7),Color("130e15a6"))
	canvas.draw_rect(box,Color("53282cce"))
	canvas.draw_rect(box.grow(-8),Color("a2674a"),false,3.0)
	canvas.draw_rect(box.grow(-17),Color("b58b51a6"),false,2.0)
	canvas.draw_rect(box.grow(-22),Color("332b3bb7"))
	var middle := box.get_center()
	for i in range(3):
		var size := 70.0-float(i)*17.0
		var diamond := PackedVector2Array([middle+Vector2(0,-size),middle+Vector2(size*0.85,0),middle+Vector2(0,size),middle+Vector2(-size*0.85,0)])
		canvas.draw_colored_polygon(diamond,[Color("b88653"),Color("44272e"),Color("d0b071")][i])
	for n in range(11):
		for side in [box.position.y+2,box.end.y-4]:
			canvas.draw_rect(Rect2(box.position.x+10+float(n)*24.0,side,10,3),Color("e4b7859c"))

static func _banner(canvas: CanvasItem, at: Vector2, kind: String) -> void:
	var w := 154.0 if kind in ["dergah","tekke","mescit"] else 118.0
	var panel := Rect2(at.x-w/2.0,at.y-36,w,96)
	canvas.draw_rect(panel.grow(5),Color("1c1515"))
	canvas.draw_rect(panel,Color("24352edb") if kind in ["mescit","tekke"] else Color("3c262ada"))
	canvas.draw_rect(panel.grow(-5),Color("c19a5966"),false,2.0)
	for i in range(6):
		canvas.draw_line(Vector2(panel.position.x+6+float(i)*24.0,panel.end.y),Vector2(panel.position.x+5+float(i)*24.0,panel.end.y+9),GOLD,1.0)
	canvas.draw_line(Vector2(at.x,at.y-20),Vector2(at.x,at.y+37),GOLD,3.0)
	for side in [-1.0,1.0]:
		var leaves := PackedVector2Array([at+Vector2(0,-15),at+Vector2(side*25,10),at+Vector2(side*7,32),at+Vector2(0,20)])
		canvas.draw_polyline(leaves,GOLD,3.0,true)
	canvas.draw_circle(at+Vector2(0,15),7,Color("c7a867"))
	canvas.draw_circle(at+Vector2(0,15),3,Color("37403a"))
	canvas.draw_rect(Rect2(at.x-5,at.y-37,10,4),Color("dcb678"))

static func _carving(canvas: CanvasItem, at: Vector2) -> void:
	canvas.draw_rect(Rect2(at-Vector2(12,36),Vector2(24,72)),Color("30201cb8"))
	canvas.draw_rect(Rect2(at-Vector2(8,32),Vector2(16,64)),Color("73553670"),false,2.0)
	for i in range(3):
		canvas.draw_circle(at+Vector2(0,-17+float(i)*18.0),3.0,Color("ba8f55"))

static func _wall_candle(canvas: CanvasItem, at: Vector2, seconds: float) -> void:
	var wobble := sin(seconds*3.7+at.x*0.019)*1.4
	canvas.draw_rect(Rect2(at.x-14,at.y+4,28,6),Color("191618d9"))
	canvas.draw_rect(Rect2(at.x-12,at.y+3,24,4),Color("9b734a"))
	canvas.draw_rect(Rect2(at.x-4,at.y-14,8,18),Color("eee0bc"))
	canvas.draw_rect(Rect2(at.x-1,at.y-5,2,5),Color("b38d5b"))
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(at.x-4,at.y-16),Vector2(at.x+wobble,at.y-31),Vector2(at.x+4,at.y-16),Vector2(at.x,at.y-13)]),Color("fcb956"))
	canvas.draw_circle(at+Vector2(wobble*0.5,-18),2.0,Color("fff0c0"))

static func foreground(canvas: CanvasItem, area: Rect2, seconds: float, fire_lit: bool) -> void:
	# Translucent radial candlelight, drawn after the objects but below Control labels.
	var candles := [Vector2(407,176),Vector2(875,176),Vector2(220,351),Vector2(1060,355)]
	for anchor in candles:
		var flicker := 1.0+0.065*sin(seconds*3.1+anchor.x*0.02)
		for ring in range(7,0,-1):
			canvas.draw_circle(anchor,float(ring)*19.0*flicker,Color(1.0,0.62,0.27,0.006 if ring>3 else 0.012))
	if fire_lit:
		for ring in range(7,0,-1):
			canvas.draw_circle(Vector2(920,265),float(ring)*24.0,Color(1.0,0.43,0.18,0.007))
	# Vignette falls on room edges, never on outside UI/status bars.
	for layer in range(9):
		var margin := float(layer)*8.0
		var alpha := 0.027+float(layer)*0.003
		var tint := Color(0.025,0.024,0.032,alpha)
		canvas.draw_rect(Rect2(area.position.x+margin,area.position.y+78,9,area.size.y-78-margin),tint)
		canvas.draw_rect(Rect2(area.end.x-margin-9,area.position.y+78,9,area.size.y-78-margin),tint)
		canvas.draw_rect(Rect2(area.position.x+margin,area.end.y-margin-8,area.size.x-2*margin,8),tint)
