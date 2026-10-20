extends Node2D

var life

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

static func record_visible(record: Dictionary, region: String) -> bool:
	return record.get("region", "") == region and bool(record.get("buried",false))

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var area: Rect2 = life.zones.bounds(life.state.data.region_id,"cemetery")
	draw_texture_rect(preload("res://assets/visual/village/cemetery_perimeter.png"),area,false)
	for record in life.powers.data().deaths.values():
		if not record_visible(record,life.state.data.region_id): continue
		var at: Vector2 = life.burials.position_for(record)
		var stone: Texture2D = preload("res://assets/visual/village/gravestone.png")
		var size := stone.get_size() * (32.0 / stone.get_height())
		draw_texture_rect(stone,Rect2(at-Vector2(size.x*0.5,size.y-5),size),false)
		if life.game.player.position.distance_to(at)<80:
			draw_string(ThemeDB.fallback_font,at+Vector2(-20,-35),str(record.name)+" · E",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("e2d4a8"))
