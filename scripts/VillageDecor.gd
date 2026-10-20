extends Node2D
## Painterly village surface pass. Visual only: does not touch roads used by AI,
## physics bodies, gathering sites, housing doors, or persistence.
const COBBLE := preload("res://assets/graphics/painterly/road_cobble.png")
const DIRT := preload("res://assets/graphics/painterly/road_earth.png")
const ROADS: Array = [
	[Vector2(420,885),Vector2(1050,870),Vector2(1260,870),Vector2(1550,930),Vector2(2110,920)],
	[Vector2(1250,340),Vector2(1250,800),Vector2(1280,1130),Vector2(1280,1550)],
	[Vector2(510,720),Vector2(900,720),Vector2(1190,840)],
	[Vector2(1320,900),Vector2(1690,730),Vector2(1990,750)],
	[Vector2(650,1110),Vector2(935,1215),Vector2(1275,1050)],
	[Vector2(1280,1100),Vector2(1700,1210),Vector2(2050,1240)]
]
var winter_mode: bool = false
var wetness: float = 0.0
var snow_cover: float = 0.0
var night_factor: float = 0.0
var rain_visual_clock: float = 0.0
var rain_redraw_timer: float = 0.0

func set_winter(enabled: bool) -> void:
	winter_mode = enabled

func set_surface_state(wet: float, snow: float, _season: String) -> void:
	var new_wet: float = clampf(wet,0.0,1.0)
	var new_snow: float = clampf(snow,0.0,1.0)
	if absf(new_wet-wetness)<0.02 and absf(new_snow-snow_cover)<0.02:
		return
	wetness = new_wet
	snow_cover = new_snow
	queue_redraw()

func set_night_factor(value: float) -> void:
	var next_factor: float = clampf(value,0.0,1.0)
	if absf(next_factor-night_factor) > 0.025:
		night_factor = next_factor
		queue_redraw()

func _process(delta: float) -> void:
	if wetness <= 0.05:
		return
	rain_visual_clock += delta
	rain_redraw_timer -= delta
	if rain_redraw_timer <= 0.0:
		rain_redraw_timer = 0.22
		queue_redraw()

func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	queue_redraw()

func _strip(a: Vector2, b: Vector2, width: float, tint: Color, texture: Texture2D) -> void:
	var side: Vector2 = (b-a).normalized().orthogonal()*width*0.5
	var points := PackedVector2Array([a+side,b+side,b-side,a-side])
	var uvs := PackedVector2Array([(a+side)/256.0,(b+side)/256.0,(b-side)/256.0,(a-side)/256.0])
	draw_polygon(points,PackedColorArray([tint]),uvs,texture)

func _draw() -> void:
	# Walkable geometry is unchanged. Organic roadside transition with real tiling PNGs.
	for index in range(ROADS.size()):
		var points: PackedVector2Array = PackedVector2Array(ROADS[index])
		draw_polyline(points,Color("1d26227c"),111.0,false)
		draw_polyline(points,Color("735b43bd"),99.0,false)
		for edge in range(points.size()-1):
			var a: Vector2 = points[edge]
			var b: Vector2 = points[edge+1]
			_strip(a,b,93.0,Color(0.96,0.87,0.75,0.84),DIRT)
			_strip(a,b,63.0,Color(0.84,0.80,0.71,0.90),COBBLE)
		for center in points:
			draw_circle(center,30.0,Color("7b7364",0.40))
	# The old 330x360 brown painted rectangle is replaced by irregular cobbles.
	var plaza := PackedVector2Array([
		Vector2(1127,751),Vector2(1373,747),Vector2(1430,776),
		Vector2(1449,1007),Vector2(1408,1097),Vector2(1150,1100),
		Vector2(1096,1051),Vector2(1094,816)
	])
	var uv := PackedVector2Array()
	for p in plaza:
		uv.append(p/256.0)
	draw_colored_polygon(plaza,Color("1a2420a8"))
	draw_polygon(plaza,PackedColorArray([Color(0.96,0.91,0.83,0.95)]),uv,COBBLE)
	draw_polyline(plaza,Color("b6aa83b0"),5.0,true)
	draw_polyline(plaza,Color("232d2d9c"),2.0,true)
	var rng := RandomNumberGenerator.new()
	rng.seed=20261020
	# Painted lichen and fractured stones, deterministic and subtle.
	for i in range(95):
		var p := Vector2(rng.randf_range(1110,1426),rng.randf_range(780,1072))
		if not Geometry2D.is_point_in_polygon(p,plaza):
			continue
		draw_line(p,p+Vector2(rng.randf_range(3,11),0),Color("d9c49e63") if i%3==0 else Color("43534574"),1.0)
	# Worn farmland and planted rows.
	for f in [Rect2(1430,1342,286,191),Rect2(1780,1440,232,135)]:
		draw_rect(f.grow(9),Color("17251cc9"))
		draw_texture_rect(DIRT,f,true,Color(0.85,0.79,0.72,1.0))
		for row in range(7):
			var y: float=f.position.y+16.0+float(row)*22.0
			draw_line(Vector2(f.position.x+9,y),Vector2(f.end.x-9,y),Color("302e27e8"),6.0)
			for col in range(int((f.size.x-25)/18)):
				var x: float=f.position.x+14.0+float(col)*18.0
				draw_line(Vector2(x,y+2),Vector2(x+rng.randf_range(-2,2),y-9),Color("628457") if (row+col)%2==0 else Color("aa9d57"),2.0)
	# Soft-edged water, shore foam, and wet rocks at the fisherman's pond.
	draw_circle(Vector2(2275,1335),114,Color("242c28ba"))
	draw_circle(Vector2(2275,1335),106,Color("7c795cc2"))
	draw_circle(Vector2(2275,1335),99,Color("1b3c44"))
	draw_circle(Vector2(2275,1335),88,Color("265864"))
	for i in range(30):
		var x: float=rng.randf_range(2202,2344)
		var y: float=rng.randf_range(1277,1387)
		draw_line(Vector2(x,y),Vector2(x+rng.randf_range(9,23),y),Color("91abb299"),1.4)
	for i in range(35):
		var angle: float=TAU*float(i)/35.0
		var p: Vector2=Vector2(2275,1335)+Vector2(cos(angle)*109.0,sin(angle)*105.0)
		draw_circle(p,rng.randf_range(3,8),Color("575f4d"))
	# Loggers' clearing and cobbled merchant stalls remain visual only.
	draw_circle(Vector2(2160,410),104,Color("674c36ae"))
	for i in range(20):
		var p := Vector2(2160,410)+Vector2(rng.randf_range(-86,86),rng.randf_range(-62,62))
		draw_circle(p,5.0,Color("473627"))
		draw_circle(p,2.5,Color("b2a178"))
	for p in [Vector2(1355,1036),Vector2(1398,1013),Vector2(1330,993)]:
		draw_rect(Rect2(p+Vector2(-21,-7),Vector2(44,18)),Color("281c1acd"))
		draw_rect(Rect2(p+Vector2(-18,-10),Vector2(39,7)),Color("a27a4b"))
	# Ground flowers and pebbles: never generate a random new map on redraw.
	for i in range(530):
		var p := Vector2(rng.randf_range(48,2460),rng.randf_range(42,1621))
		var c := Color("a4b08480") if i%4==0 else (Color("2a563d9c") if i%2 else Color("dac39673"))
		draw_line(p,p+Vector2(rng.randf_range(-2,2),rng.randf_range(-4,2)),c,1.0)
	if wetness>0.02:
		# Wet roads receive localized darkening, not a fullscreen brown/blue veil.
		# No gameplay/nav/physics data are changed by these draw calls.
		for path in ROADS:
			var road_line: PackedVector2Array = PackedVector2Array(path)
			draw_polyline(road_line,Color(0.035,0.09,0.10,wetness*0.29),74.0,false)
			for segment in range(road_line.size()-1):
				var a: Vector2 = road_line[segment]
				var b: Vector2 = road_line[segment+1]
				var forward: Vector2 = (b-a).normalized()
				var side: Vector2 = forward.orthogonal()
				var steps: int = maxi(2,int(a.distance_to(b)/32.0))
				for point_index in range(steps):
					# Shallow puddles live on the actual road strip.
					var center: Vector2 = a.lerp(b,(float(point_index)+0.45)/float(steps))
					var offset: float = sin(float(point_index)*9.1+float(segment)*3.3)*21.0
					center += side*offset
					if (point_index+segment)%3 != 0:
						continue
					var radius: float = (5.0+float((point_index*5+segment*7)%10))*wetness
					draw_set_transform(center,0.0,Vector2(1.55,0.53))
					draw_circle(Vector2.ZERO,radius,Color(0.065,0.17,0.20,wetness*0.64))
					draw_arc(Vector2.ZERO,radius*0.86,0.18,PI-0.26,10,Color(0.65,0.77,0.78,wetness*0.32),1.2)
					draw_set_transform(Vector2.ZERO)
					var stripe: float = 4.0+float((point_index*7)%7)
					draw_line(center+Vector2(-stripe,-1),center+Vector2(stripe,-1),Color(0.62,0.78,0.83,wetness*0.31),1.0)
		# Small localized specular patches across the town square.
		for i in range(110):
			var p := Vector2(rng.randf_range(1106,1440),rng.randf_range(768,1085))
			if not Geometry2D.is_point_in_polygon(p,plaza):
				continue
			var shine: float = 0.07+0.14*(0.5+0.5*sin(rain_visual_clock*0.8+float(i)*2.41))
			draw_line(p,p+Vector2(3.0+float(i%7),-0.8),Color(0.57,0.75,0.78,wetness*shine),1.15)
		# Lantern reflections brighten wet stones after dusk without fake 3D PBR.
		for flame in [Vector2(1000,800),Vector2(1530,850),Vector2(1200,1080),Vector2(1610,615),Vector2(890,640)]:
			var amount: float = wetness*night_factor
			for ring in range(5,0,-1):
				var radius: float = float(ring)*15.0
				draw_set_transform(flame+Vector2(0,10),0.0,Vector2(1.0,0.40))
				draw_circle(Vector2.ZERO,radius,Color(1.0,0.54,0.18,amount*0.018))
				draw_set_transform(Vector2.ZERO)
			for glint in range(5):
				var distance: float = float(glint)*14.0+8.0
				draw_line(flame+Vector2(-15+float(glint%3)*4,distance),flame+Vector2(18-float(glint%2)*4,distance),Color(1.0,0.68,0.35,amount*(0.22-float(glint)*0.034)),1.1)
		# Damp soil is locally saturated, not an opaque tint over all vegetation.
		for i in range(46):
			var p := Vector2(rng.randf_range(85,2410),rng.randf_range(90,1545))
			draw_circle(p,rng.randf_range(3,8)*wetness,Color(0.055,0.13,0.13,wetness*0.32))
	if snow_cover>0.02:
		draw_rect(Rect2(0,0,2496,1664),Color(0.81,0.89,0.95,snow_cover*0.52))
		for i in range(int(200+650.0*snow_cover)):
			var p := Vector2(rng.randf_range(10,2480),rng.randf_range(20,1640))
			draw_rect(Rect2(p,Vector2(rng.randf_range(2,6),rng.randf_range(1,3))),Color(0.94,0.97,1.0,snow_cover*0.94))
