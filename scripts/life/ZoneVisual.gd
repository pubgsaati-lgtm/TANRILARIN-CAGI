extends Node2D
var life
var kind := ""

func _process(_delta: float) -> void:
	if kind=="hunting": queue_redraw()

func _draw() -> void:
	var area: Rect2 = life.zones.bounds(life.state.data.region_id,kind)
	if kind=="water":
		# Dock walking surface aligns with the existing fishing job/resource center.
		draw_texture_rect(preload("res://assets/visual/props/pond.png"),area,false)

	if kind=="hunting":
		var count: int = mini(8,life.zones.remaining(life.state.data.region_id,kind))
		for index in range(count):
			var time := Time.get_ticks_msec()/1800.0+index
			var at := area.position+Vector2(35+(index%4)*45+sin(time)*12,55+int(index/4)*55+cos(time)*8)
			draw_circle(at,9,Color("9b8061"))
			draw_circle(at+Vector2(8,-7),5,Color("bca383"))
			draw_line(at+Vector2(-5,5),at+Vector2(-5,15),Color("57483b"),2)
			draw_line(at+Vector2(5,5),at+Vector2(5,15),Color("57483b"),2)
