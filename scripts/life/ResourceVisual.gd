extends Node2D
var kind := ""
func _draw() -> void:
	match kind:
		"fish":
			draw_set_transform(Vector2(15,0),0,Vector2(1.7,0.7))
			draw_circle(Vector2.ZERO,60,Color("506b60"))
			draw_circle(Vector2.ZERO,51,Color("3d6f82"))
			for row in range(4):
				draw_line(Vector2(-30,-30+row*17),Vector2(30,-30+row*17),Color("85b3b1"),2)
			draw_set_transform(Vector2.ZERO)
			draw_line(Vector2(-45,0),Vector2(0,-35),Color("b99765"),3)
		"stone":
			for index in range(6):
				var at := Vector2(index*19-50,(index%2)*16)
				draw_colored_polygon(PackedVector2Array([at+Vector2(-17,0),at+Vector2(-8,-25),at+Vector2(13,-20),at+Vector2(20,0)]),Color("90918b"))
				draw_line(at+Vector2(-8,-25),at+Vector2(5,-13),Color("d2c79d"),3)
		"field":
			draw_rect(Rect2(-65,-35,130,65),Color("785c3e"))
			for row in range(4):
				for column in range(8):
					var at := Vector2(-55+column*15,-25+row*15)
					draw_line(at+Vector2(0,6),at-Vector2(0,6),Color("77964b"),3)
					draw_circle(at-Vector2(0,5),3,Color("d2b75d"))
		"forest":
			for index in range(3):
				var at := Vector2(-40+index*40,index%2*20)
				draw_rect(Rect2(at-Vector2(4,35),Vector2(8,35)),Color("705337"))
				draw_circle(at-Vector2(0,45),24,Color("405e3c"))
				draw_circle(at-Vector2(5,50),16,Color("627b45"))
