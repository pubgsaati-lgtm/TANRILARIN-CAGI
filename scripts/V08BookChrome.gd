extends Control
## Two parchment leaves + stitched leather binding. Visual only; editors remain real TextEdits.
const GOLD := Color("cda663")
const INK := Color("3a291b")
const PAPER := Color("e6cea5")
const EDGE := Color("84603b")
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1120,526)

func _draw() -> void:
	draw_rect(Rect2(12,12,1096,400),Color("211815"))
	draw_rect(Rect2(16,16,1088,393),Color("70462d"))
	draw_rect(Rect2(23,23,1074,380),Color("281b18"))
	# Two leaves built from layered polygons with torn page edges.
	for p in range(2):
		var x: float = 35.0+float(p)*532.0
		draw_rect(Rect2(x+6,34,516,361),Color("745438"))
		draw_rect(Rect2(x+2,30,516,361),Color("ac8153"))
		draw_rect(Rect2(x,27,516,361),PAPER)
		draw_rect(Rect2(x+8,36,500,343),Color("ead5b2"))
		draw_rect(Rect2(x+20,47,475,319),Color(0.67,0.44,0.24,0.12),false,1.4)
		for line_i in range(12):
			var yy: float = 59.0+float(line_i)*26.0
			var from: Vector2 = Vector2(x+32,yy)
			var to: Vector2 = Vector2(x+484,yy)
			draw_line(from,to,Color(0.47,0.29,0.14,0.06),1.0)
		for corner in [Vector2(x+24,51),Vector2(x+493,51),Vector2(x+24,363),Vector2(x+493,363)]:
			draw_circle(corner,2.4,Color("aa7940"))
	# Recessed spine and central red binding ribbon.
	draw_rect(Rect2(547,28,22,357),Color("35201b"))
	draw_rect(Rect2(553,29,11,361),Color("793a30"))
	draw_line(Vector2(553,38),Vector2(553,370),GOLD,1.6)
	draw_line(Vector2(563,38),Vector2(563,370),Color("542a20"),1.6)
	for y in range(65,360,26):
		draw_line(Vector2(552,y),Vector2(563,y+11),Color(0.97,0.75,0.40,0.5),1.4)
	# Dark bookcase shelf below the opened book.
	draw_rect(Rect2(18,423,1084,96),Color("151719"))
	draw_rect(Rect2(18,423,1084,96),Color("8b5d32"),false,2)
	draw_line(Vector2(35,436),Vector2(1084,436),GOLD,1.0)
	for end_x in [26.0,1094.0]:
		draw_circle(Vector2(end_x,437),5.0,GOLD)
		draw_circle(Vector2(end_x,504),5.0,GOLD)
	draw_string(ThemeDB.fallback_font,Vector2(66,87),"KİTABIN ADI",HORIZONTAL_ALIGNMENT_LEFT,-1,13,INK)
	draw_string(ThemeDB.fallback_font,Vector2(66,168),"SOL SAYFA",HORIZONTAL_ALIGNMENT_LEFT,-1,14,INK)
	draw_string(ThemeDB.fallback_font,Vector2(605,168),"SAĞ SAYFA",HORIZONTAL_ALIGNMENT_LEFT,-1,14,INK)
