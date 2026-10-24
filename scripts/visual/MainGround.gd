extends Node2D
## Flat screen-space geometry: all original roads and gameplay coordinates remain.
const SURFACE = preload("res://shaders/visual/surface.gdshader")
const ART := "res://assets/visual/materials/"
var materials: Dictionary = {}
var extent := Vector2(2496,1664)
var replace_legacy_roads: bool = false

class ExpansionPlots extends Node2D:
	func _draw() -> void:
		for column in 3:
			for row in 2:
				draw_rect(Rect2(2620+column*230,560+row*550,160,170),Color("b1ad78"),false,3)

func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	for kind in ["grass","stone","mud","wood"]:
		var mat := ShaderMaterial.new()
		mat.shader = SURFACE
		for entry in [["normal_map","_normal"],["ao_map","_ao"],["roughness_map","_roughness"]]:
			mat.set_shader_parameter(entry[0],load(ART+kind+entry[1]+".png"))
		mat.set_shader_parameter("ao_strength",0.30)
		mat.set_shader_parameter("normal_strength",0.38)
		mat.set_shader_parameter("detail_contrast",0.55 if kind=="mud" else 0.72)
		mat.set_shader_parameter("color_saturation",0.68 if kind=="grass" else 0.8)
		if kind=="mud": mat.set_shader_parameter("soil_blend",0.48)
		materials[kind] = mat
	patch(rect_points(Rect2(Vector2.ZERO,extent)), "grass", 160.0)
	if not replace_legacy_roads:
		_paint_original_roads()
	if extent.x > 2496:
		patch(rect_points(Rect2(2496,950,extent.x-2496,75)),"mud",220.0)
		for column in 3:
			patch(rect_points(Rect2(2665+column*230,330,45,1170)),"mud",220.0)
		var markers := ExpansionPlots.new()
		markers.name = "ExpansionPlotMarkers"
		add_child(markers)
		for index in 35:
			var tree := Sprite2D.new()
			tree.texture = preload("res://assets/visual/props/tree.png")
			tree.position = Vector2(2530+(index*97)%720,80+(index*41)%200)
			tree.offset.y = -tree.texture.get_height()*0.5
			tree.scale = Vector2.ONE*(44.0/tree.texture.get_height())
			tree.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			add_child(tree)

func _paint_original_roads() -> void:
	# Original baked ground's trunk roads and central elliptical square.
	patch(rect_points(Rect2(0,793,extent.x,58)), "mud",220.0)
	patch(rect_points(Rect2(1220,0,60,extent.y)), "mud",220.0)
	patch(rect_points(Rect2(600,534,1300,52)), "mud",220.0)
	patch(rect_points(Rect2(430,1074,1670,52)), "mud",220.0)
	var square := PackedVector2Array()
	for i in 64: square.append(Vector2(1250,812)+Vector2(cos(i*TAU/64)*(250+8*sin(i*0.7)),sin(i*TAU/64)*(180+7*cos(i*0.9))))
	patch(square,"mud",220.0)
	for path in preload("res://scripts/VillageDecor.gd").ROADS:
		for i in range(path.size()-1):
			var a: Vector2 = path[i]
			var b: Vector2 = path[i+1]
			var edge := (b-a).normalized().orthogonal()*27.0
			patch(PackedVector2Array([a-edge,b-edge,b+edge,a+edge]),"mud",220.0)
		for point: Vector2 in path:
			var cap := PackedVector2Array()
			for i in 20: cap.append(point+Vector2.from_angle(i*TAU/20)*27)
			patch(cap,"mud",220.0)
	# Small worn stone aprons, instead of paving the entire village.
	patch(rect_points(Rect2(1190,740,120,100)),"stone",160.0)
	patch(rect_points(Rect2(1660,1170,100,64)),"stone",160.0)

func rect_points(area: Rect2) -> PackedVector2Array:
	return PackedVector2Array([area.position,Vector2(area.end.x,area.position.y),area.end,Vector2(area.position.x,area.end.y)])

func patch(points: PackedVector2Array, kind: String, tile_size: float) -> void:
	var surface := Polygon2D.new()
	surface.polygon = points
	var coordinates := PackedVector2Array()
	for point in points: coordinates.append(point * 512.0/tile_size)
	surface.uv = coordinates
	surface.texture = load(ART+kind+".png")
	surface.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	surface.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	surface.material = materials[kind]
	add_child(surface)
	if kind=="grass": return
	# Fade the verge into the grass instead of exposing geometric patch edges.
	var count := points.size()
	var ring := PackedVector2Array(points)
	var colors := PackedColorArray()
	for index in range(count): colors.append(Color.WHITE)
	for index in range(count):
		var previous: Vector2 = points[posmod(index-1,count)]
		var current: Vector2 = points[index]
		var next: Vector2 = points[(index+1)%count]
		var outward: Vector2 = ((current-previous).normalized().orthogonal()+(next-current).normalized().orthogonal()).normalized()
		ring.append(current+outward*(18.0 if kind=="mud" else 9.0))
		colors.append(Color(1,1,1,0))
	var edges := Polygon2D.new()
	edges.polygon = ring
	edges.vertex_colors = colors
	var triangles: Array = []
	var ring_uv := PackedVector2Array()
	for point in ring: ring_uv.append(point*512.0/tile_size)
	for index in range(count):
		var next := (index+1)%count
		triangles.append(PackedInt32Array([index,next,count+next]))
		triangles.append(PackedInt32Array([index,count+next,count+index]))
	edges.polygons = triangles
	edges.uv = ring_uv
	edges.texture = surface.texture
	edges.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	edges.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	edges.material = materials[kind]
	add_child(edges)

func apply_environment(wetness: float, snow: float, season: String) -> void:
	for mat: ShaderMaterial in materials.values():
		mat.set_shader_parameter("wetness",clampf(wetness,0,1))
		mat.set_shader_parameter("snow_amount",clampf(snow,0,1))
	var tint := Color.WHITE
	if season == "Sonbahar": tint = Color(1.04,0.88,0.70)
	if season == "Yaz": tint = Color(1.03,0.98,0.81)
	materials["grass"].set_shader_parameter("season_tint",tint)
