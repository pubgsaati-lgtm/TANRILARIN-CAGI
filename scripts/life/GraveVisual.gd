extends Node2D

var life

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var area: Rect2 = life.zones.bounds(life.state.data.region_id,"cemetery")
	draw_rect(area,Color("59604c"))
	draw_rect(area.grow(-5),Color("a19e80"),false,3)
	draw_string(ThemeDB.fallback_font,area.position+Vector2(130,25),"KÖY MEZARLIĞI",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("e2d4a8"))
	for record in life.powers.data().deaths.values():
		if record.region!=life.state.data.region_id or not record.buried: continue
		var at: Vector2 = life.burials.position_for(record)
		draw_rect(Rect2(at+Vector2(-12,0),Vector2(24,22)),Color("635f45"))
		draw_circle(at+Vector2(0,-17),11,Color("9b9d91"))
		draw_rect(Rect2(at+Vector2(-11,-17),Vector2(22,22)),Color("9b9d91"))
		draw_line(at+Vector2(-6,-13),at+Vector2(6,-13),Color("454c49"),2)
		draw_line(at+Vector2(-6,-7),at+Vector2(6,-7),Color("454c49"),2)
		if life.game.player.position.distance_to(at)<80:
			draw_string(ThemeDB.fallback_font,at+Vector2(-20,-35),str(record.name)+" · E",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("e2d4a8"))
