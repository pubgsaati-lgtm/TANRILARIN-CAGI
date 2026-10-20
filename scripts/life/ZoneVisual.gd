extends Node2D
var life
var kind := ""

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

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
			var sheep: Texture2D = preload("res://assets/visual/village/sheep.png")
			var size := sheep.get_size() * (42.0 / sheep.get_width())
			draw_texture_rect(sheep,Rect2(at-Vector2(size.x*0.5,size.y),size),false)
