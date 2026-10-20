extends Node2D
var person
func _process(_delta: float) -> void: queue_redraw()
func _draw() -> void:
	if person == null or not person.data.has("uniform"): return
	if person.data.get("uniform_mode","daily")=="hidden": return
	if person.data.get("uniform_mode","daily") == "meeting" and not person.data.has("gathering_venue") and person.move_mode not in ["life_meeting","life_gathering","ritual"]: return
	paint(self,Vector2.ZERO,person.data.uniform,person.facing,person.frame_idx if person.walking else 0,int(person.data.get("age",30))<16)

static func paint(canvas: CanvasItem, at: Vector2, uniform: Dictionary, facing: int, frame: int = 0, child: bool = false) -> void:
	var colors: Dictionary = preload("res://scripts/life/Tailoring.gd").COLORS
	var primary := Color(colors.get(uniform.get("primary",""),"8f293c"))
	var secondary := Color(colors.get(uniform.get("secondary",""),"c8a251"))
	var size := 0.78 if child else 1.0
	var side := facing in [1,2]
	var width := 7.0 if side else 10.0
	var sway := sin(frame*PI/2)*1.0
	var center := at+Vector2(0,-23)*size
	canvas.draw_colored_polygon(PackedVector2Array([center+Vector2(-width,-11)*size,center+Vector2(width,-11)*size,center+Vector2(width+2+sway,12)*size,center+Vector2(-width-2+sway,12)*size]),primary)
	canvas.draw_line(center+Vector2(-width,0)*size,center+Vector2(width,0)*size,secondary,2*size)
	if uniform.get("headwear","none")=="cap":
		canvas.draw_style_box(_cap_style(secondary),Rect2(at+Vector2(-8,-51)*size,Vector2(16,5)*size))
	elif uniform.get("headwear","none")=="hood":
		canvas.draw_arc(at+Vector2(0,-42)*size,10*size,PI,TAU,16,primary,4*size)
	# Chest emblems are not painted through the back or profile of the garment.
	if facing==0:
		if uniform.get("emblem")=="circle": canvas.draw_arc(center+Vector2(0,-5)*size,3*size,0,TAU,12,secondary,1)
		else:
			canvas.draw_line(center+Vector2(-3,-5)*size,center+Vector2(3,-5)*size,secondary,1)
			canvas.draw_line(center+Vector2(0,-8)*size,center+Vector2(0,-2)*size,secondary,1)

static func _cap_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(3)
	return style
