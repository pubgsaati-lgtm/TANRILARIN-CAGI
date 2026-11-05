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

func configure_environment(style: Dictionary, sun: float, rain: float, snow: float = 0.0, fog: float = 0.0) -> void:
	if not style.has("night_backplate"):
		if material!=null and material.shader!=preload("res://shaders/visual/window_time.gdshader"): material = null
		configure_windows(style.get("window_panes",[]),sun,rain)
		if material!=null:
			material.set_shader_parameter("snow",snow)
			material.set_shader_parameter("fog",fog)
		return
	if material==null or material.shader!=preload("res://shaders/visual/upper_weather.gdshader"):
		material = ShaderMaterial.new()
		material.shader = preload("res://shaders/visual/upper_weather.gdshader")
	var night := preload("res://scripts/visual/ImportedMaterials.gd").texture({"path":style.night_backplate})
	material.set_shader_parameter("night_texture",night)
	material.set_shader_parameter("daylight",clampf(sun,0.0,1.0))
	material.set_shader_parameter("rain",clampf(rain,0.0,1.0))
	material.set_shader_parameter("snow",clampf(snow,0.0,1.0))
	material.set_shader_parameter("fog",clampf(fog,0.0,1.0))
	material.set_shader_parameter("image_area",Vector4(texture_area.position.x,texture_area.position.y,texture_area.size.x,texture_area.size.y))
	var regions := PackedVector4Array()
	for r in style.get("rain_regions",[]).slice(0,16): regions.append(Vector4(r[0],r[1],r[2],r[3]))
	material.set_shader_parameter("region_count",regions.size())
	regions.resize(16)
	material.set_shader_parameter("rain_regions",regions)
