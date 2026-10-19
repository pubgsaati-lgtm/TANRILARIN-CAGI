extends Control
## In-book parchment/background drawn beneath real interactive TextEdits.
func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=Vector2(1110,520)
func _draw() -> void:
	draw_rect(Rect2(12,10,1086,402),Color("241713"))
	draw_rect(Rect2(20,17,1070,387),Color("70472a"))
	for i in range(2):
		var x: float=34.0+float(i)*530.0
		draw_rect(Rect2(x+5,29,511,364),Color("896442"))
		draw_rect(Rect2(x,25,511,363),Color("e4cba3"))
		draw_rect(Rect2(x+11,37,489,338),Color("ead8b6"))
		draw_rect(Rect2(x+20,48,470,315),Color("aa8053"),false,1)
		for j in range(11):
			var y: float=75.0+float(j)*25.0
			draw_line(Vector2(x+27,y),Vector2(x+483,y),Color(0.39,0.25,0.14,0.07),1)
	draw_rect(Rect2(543,27,20,363),Color("3e241d"))
	draw_rect(Rect2(549,28,9,361),Color("883d30"))
	for j in range(12):
		draw_line(Vector2(545,53+j*27),Vector2(558,64+j*27),Color("bb874e"),1)
	draw_rect(Rect2(18,422,1080,95),Color("171719"))
	draw_rect(Rect2(18,422,1080,95),Color("aa7842"),false,2)
	for corner in [Vector2(25,23),Vector2(1084,23),Vector2(25,399),Vector2(1084,399)]:
		var direction := Vector2(1 if corner.x < 100 else -1,1 if corner.y < 100 else -1)
		draw_line(corner,corner+Vector2(42,0)*direction,Color("dfbd79"),2)
		draw_line(corner,corner+Vector2(0,34)*direction,Color("dfbd79"),2)
		draw_circle(corner+direction*Vector2(8,8),3,Color("dfbd79"))
	draw_string(ThemeDB.fallback_font,Vector2(64,85),"KİTABIN ADI",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("52371f"))
	draw_string(ThemeDB.fallback_font,Vector2(65,162),"SOL SAYFA",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("52371f"))
	draw_string(ThemeDB.fallback_font,Vector2(596,162),"SAĞ SAYFA",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("52371f"))
