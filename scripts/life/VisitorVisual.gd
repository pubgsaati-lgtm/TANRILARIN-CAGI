extends Node2D
var life
const TEXTURE = preload("res://assets/characters/koylu_3.png")
func _process(delta: float) -> void:
	if life == null: return
	for visitor in life.population.data().visitors.values():
		if visitor.status != "visiting" or visitor.region != life.state.data.region_id: continue
		var at := Vector2(float(visitor.get("x",1250)),float(visitor.get("y",1460)))
		var target := Vector2(1570,560)
		var route: PackedVector2Array = life.game.world.find_route(at,target)
		if route.size()>1: at = at.move_toward(route[1],55*delta)
		visitor.x = at.x
		visitor.y = at.y
	queue_redraw()
func _draw() -> void:
	if life == null: return
	for visitor in life.population.data().visitors.values():
		if visitor.status != "visiting" or visitor.region != life.state.data.region_id: continue
		var at := Vector2(float(visitor.get("x",1250)),float(visitor.get("y",1460)))
		var dimensions := TEXTURE.get_size()/4
		var frame := int(Time.get_ticks_msec()/180)%4
		draw_texture_rect_region(TEXTURE,Rect2(at-Vector2(20,44),Vector2(40,48)),Rect2(Vector2(dimensions.x*frame,dimensions.y*3),dimensions))
		draw_string(ThemeDB.fallback_font,at+Vector2(-30,-50),str(visitor.name)+" · "+str(visitor.get("purpose","yolcu")),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("e0c796"))
