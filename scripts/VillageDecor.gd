extends Node2D
## V0.4 environmental pass: pixel-edged footpaths, farm, pond, market, stumps and props.
## Drawn under residents and buildings; no external art or Godot editor dependency.
const HD_ROAD := preload("res://assets/graphics/materials/stone_albedo_ao.png")
const ROADS: Array = [
	[Vector2(420, 885), Vector2(1050, 870), Vector2(1260, 870), Vector2(1550, 930), Vector2(2110, 920)],
	[Vector2(1250, 340), Vector2(1250, 800), Vector2(1280, 1130), Vector2(1280, 1550)],
	[Vector2(510, 720), Vector2(900, 720), Vector2(1190, 840)],
	[Vector2(1320, 900), Vector2(1690, 730), Vector2(1990, 750)],
	[Vector2(650, 1110), Vector2(935, 1215), Vector2(1275, 1050)],
	[Vector2(1280, 1100), Vector2(1700, 1210), Vector2(2050, 1240)]
]
var winter_mode: bool = false
var wetness: float = 0.0
var snow_cover: float = 0.0
var surface_refresh: float = 0.0

func set_winter(enabled: bool) -> void:
	# Compatibility with older village code; does not instantly create snow.
	winter_mode = enabled

func set_surface_state(wet: float, snow: float, _season: String) -> void:
	var new_wet: float = clampf(wet,0.0,1.0)
	var new_snow: float = clampf(snow,0.0,1.0)
	if absf(new_wet-wetness) < 0.02 and absf(new_snow-snow_cover) < 0.02:
		return
	wetness = new_wet
	snow_cover = new_snow
	queue_redraw()

const PALETTE_DIRT := Color(0.29,0.24,0.17,0.89)
const PATH_EDGE := Color(0.13,0.15,0.11,0.53)
const PATH_CENTER := Color(0.47,0.39,0.27,0.65)

func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	# Order is controlled by World.gd: grass first, details second.
	queue_redraw()

func _draw() -> void:
	# Wide dark soil edges and warm trampled earth inside.
	for path in ROADS:
		var points: PackedVector2Array = PackedVector2Array(path)
		draw_polyline(points, PATH_EDGE, 98.0, false)
		draw_polyline(points, PALETTE_DIRT, 84.0, false)
		draw_polyline(points, PATH_CENTER, 53.0, false)
		# Textured cobble strips stay purely visual; paths/AI collision unchanged.
		for edge in range(points.size()-1):
			var a: Vector2 = points[edge]
			var b: Vector2 = points[edge+1]
			var side: Vector2 = (b-a).normalized().orthogonal()*35.0
			var vertices := PackedVector2Array([a+side,b+side,b-side,a-side])
			var uv := PackedVector2Array([(a+side)/256.0,(b+side)/256.0,(b-side)/256.0,(a-side)/256.0])
			draw_polygon(vertices,PackedColorArray([Color(0.78,0.73,0.66,0.79)]),uv,HD_ROAD)
	# Town square: layered irregular cobblestone surface.
	draw_rect(Rect2(Vector2(1115, 750), Vector2(330, 360)), Color(0.14,0.16,0.15,0.62))
	draw_rect(Rect2(Vector2(1130, 761), Vector2(298, 330)), Color(0.30,0.31,0.27,0.75))
	draw_texture_rect(HD_ROAD,Rect2(1130,761,298,330),true,Color(0.82,0.76,0.65,0.89))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 180219
	for i in range(235):
		var x: float = rng.randf_range(1138, 1418)
		var y: float = rng.randf_range(770, 1081)
		var col: Color = Color(0.46,0.44,0.36,0.60) if i % 3 == 0 else Color(0.20,0.22,0.20,0.69)
		draw_rect(Rect2(Vector2(snappedf(x,6),snappedf(y,6)),Vector2(rng.randi_range(8,18),rng.randi_range(3,8))),col)
	# Working farmland around the southeastern edge of the town.
	for f in [Rect2(1430,1342,286,191),Rect2(1780,1440,232,135)]:
		draw_rect(f.grow(6),Color(0.09,0.13,0.08,0.90))
		draw_rect(f,Color(0.29,0.20,0.11,0.90))
		for r in range(7):
			var yy: float = f.position.y + 16 + r * 22
			draw_line(Vector2(f.position.x + 8, yy),Vector2(f.end.x - 8, yy),Color(0.10,0.12,0.08,0.9),5,false)
			for c in range(int((f.size.x - 25) / 20)):
				var xx: float = f.position.x + 14 + c * 20
				var crop_color: Color = Color(0.43,0.58,0.24) if (c+r)%3 else Color(0.67,0.57,0.25)
				draw_rect(Rect2(xx,yy-9,4,9),crop_color)
				draw_rect(Rect2(xx+5,yy-7,3,6),crop_color.darkened(0.15))
	# Forest clearing, camp and stump patches for the lumberjack.
	draw_circle(Vector2(2160,410),118,Color(0.25,0.20,0.13,0.82))
	for i in range(21):
		var angle: float = float(i) * TAU / 21.0
		var pos: Vector2 = Vector2(2160,410) + Vector2(cos(angle),sin(angle)) * rng.randf_range(45,105)
		draw_circle(pos,6,Color(0.30,0.18,0.10))
		draw_circle(pos,3,Color(0.65,0.46,0.24))
	# Water near eastern fisherman workplace.
	draw_circle(Vector2(2275,1335),108,Color(0.07,0.21,0.22,0.9))
	draw_circle(Vector2(2275,1335),93,Color(0.11,0.35,0.36,0.92))
	for i in range(26):
		var ripple: Vector2 = Vector2(rng.randf_range(2210,2335),rng.randf_range(1285,1390))
		draw_line(ripple,ripple+Vector2(rng.randf_range(9,22),0),Color(0.47,0.69,0.66,0.45),2,false)
	# Market tables, wooden carts and small stone piles.
	for pos in [Vector2(1355,1036),Vector2(1398,1013),Vector2(1330,993)]:
		draw_rect(Rect2(pos + Vector2(-21,-7),Vector2(45,18)),Color(0.17,0.10,0.06,0.95))
		draw_rect(Rect2(pos + Vector2(-18,-10),Vector2(40,8)),Color(0.55,0.32,0.15,0.94))
	for center in [Vector2(850,1060), Vector2(2130,1050)]:
		for i in range(15):
			draw_circle(center + Vector2(rng.randf_range(-25,25),rng.randf_range(-15,15)),rng.randf_range(3,7),Color(0.42,0.42,0.36,0.84))
	# Details: scattered leaves, dirt, pebbles and undergrowth.
	for i in range(1200):
		var x: float = rng.randf_range(40,2460)
		var y: float = rng.randf_range(42,1620)
		var c: Color = Color(0.20,0.34,0.18,0.72) if i % 4 != 0 else Color(0.45,0.39,0.25,0.62)
		draw_rect(Rect2(snappedf(x,4),snappedf(y,4),rng.randi_range(2,5),rng.randi_range(2,5)),c)
	# Darkened soil and road sheen remains after rain, fading as the land dries.
	if wetness > 0.01:
		draw_rect(Rect2(0,0,2496,1664),Color(0.025,0.045,0.065,wetness*0.23))
		var puddles: RandomNumberGenerator = RandomNumberGenerator.new()
		puddles.seed = 781155
		for i in range(110):
			var px: float = puddles.randf_range(80.0,2400.0)
			var py: float = puddles.randf_range(80.0,1560.0)
			var radius: float = puddles.randf_range(7.0,22.0)*wetness
			draw_circle(Vector2(px,py),radius,Color(0.11,0.22,0.27,wetness*0.52))
			draw_line(Vector2(px-radius*0.55,py-1),Vector2(px+radius*0.50,py-1),Color(0.55,0.69,0.74,wetness*0.40),1.6,false)
	# Snow builds up gradually; no instant full-winter blanket on day changes.
	if snow_cover > 0.01:
		draw_rect(Rect2(0,0,2496,1664),Color(0.79,0.86,0.92,snow_cover*0.68))
		var frost: RandomNumberGenerator = RandomNumberGenerator.new()
		frost.seed = 199703
		for i in range(int(100+snow_cover*1000.0)):
			var p: Vector2 = Vector2(frost.randf_range(0,2490),frost.randf_range(0,1660))
			var size_px: float = frost.randf_range(3.0,8.0+snow_cover*6.0)
			draw_rect(Rect2(p,Vector2(size_px,size_px*0.50)),Color(0.94,0.97,1.0,snow_cover*0.90))
