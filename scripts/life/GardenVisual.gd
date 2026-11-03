extends Node2D
var life
const CROPS=preload("res://assets/visual/props/farm.png")
const SOIL=preload("res://assets/visual/materials/mud.png")
var refresh:=0.0
func _process(delta: float) -> void:
	refresh+=delta
	if refresh<1: return
	refresh=0
	queue_redraw()
func _draw() -> void:
	if life==null: return
	for id in life.garden.data():
		var property: Dictionary=life.state.data.properties.get(id,{})
		if property.get("region")!=life.state.data.region_id: continue
		var at: Vector2=life.garden.position_for(id)
		var plot: Dictionary=life.garden.data()[id]
		draw_texture_rect_region(SOIL,Rect2(at-Vector2(34,18),Vector2(68,36)),Rect2(0,0,180,96))
		if float(plot.progress)>0:
			var growth:=clampf(float(plot.progress)/2880,0.3,1.0)
			for row in range(2):
				for column in range(4):
					var seed:=at+Vector2(-24+column*16,-8+row*16)
					draw_texture_rect_region(CROPS,Rect2(seed-Vector2(8,7)*growth,Vector2(16,14)*growth),Rect2(77,53,63,60))
					if float(plot.progress)>=2880 and plot.crop=="food.tomato": draw_circle(seed+Vector2(2,1),1.8,Color("b7482d"))
