extends Node2D
## Background is a separate draw pass below imported surfaces and furniture.
var room_texture: Texture2D
var texture_area := Rect2()
func _draw() -> void:
	draw_rect(Rect2(0,0,1280,720),Color("10151a"))
	if room_texture!=null: draw_texture_rect(room_texture,texture_area,false)

func configure_windows(rectangles: Array, sun: float, rain: float) -> void:
	if rectangles.is_empty():
		material = null
		return
	if material==null:
		var shading := ShaderMaterial.new()
		shading.shader = preload("res://shaders/visual/window_time.gdshader")
		material = shading
	var panes := PackedVector4Array()
	for raw in rectangles.slice(0,2): panes.append(Vector4(raw[0],raw[1],raw[2],raw[3]))
	var count := panes.size()
	panes.resize(2)
	material.set_shader_parameter("panes",panes)
	material.set_shader_parameter("pane_count",count)
	material.set_shader_parameter("daylight",sun)
	material.set_shader_parameter("rain",rain)
