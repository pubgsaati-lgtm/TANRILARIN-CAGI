extends Node2D
## Background is a separate draw pass below imported surfaces and furniture.
var room_texture: Texture2D
var texture_area := Rect2()
func _draw() -> void:
	draw_rect(Rect2(0,0,1280,720),Color("10151a"))
	if room_texture!=null: draw_texture_rect(room_texture,texture_area,false)
