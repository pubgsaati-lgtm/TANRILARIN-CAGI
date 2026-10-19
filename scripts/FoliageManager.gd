extends Node2D
## V0.6 foliage: all trees respond to season, age and wind, with seasonal ground flora.
var trees: Array[Node2D] = []
var original_colors: Array[Color] = []
var day_number: int = 1
var season: String = "İlkbahar"
var wind: float = 0.0
var wind_direction: float = 0.0
var snow_cover: float = 0.0
var real_clock: float = 0.0
var refresh: float = 0.0

func register_tree(tree: Node2D) -> void:
	trees.append(tree)
	original_colors.append(tree.modulate)

func set_environment(day: int, new_season: String, wind_force: float, direction: float, snow: float) -> void:
	day_number = day
	season = new_season
	wind = wind_force
	wind_direction = direction
	snow_cover = snow

func _process(delta: float) -> void:
	real_clock += delta
	refresh -= delta
	if refresh > 0.0:
		return
	refresh = 0.14
	var seasonal_progress: float = float(posmod(day_number-1,90))/90.0
	for i in range(trees.size()):
		var tree: Node2D = trees[i]
		if not is_instance_valid(tree):
			continue
		var stage: float = clampf(float(day_number+i*19)/180.0,0.0,1.0)
		var size_factor: float = 0.72 + 0.29 * stage
		if season == "İlkbahar":
			size_factor += seasonal_progress * 0.08
		elif season == "Yaz":
			size_factor += 0.08
		elif season == "Kış":
			size_factor -= 0.025
		tree.scale = Vector2.ONE * size_factor
		var color: Color = original_colors[i]
		match season:
			"İlkbahar":
				color = Color(0.74,1.0,0.71,1.0)
			"Yaz":
				color = Color(0.92,1.0,0.91,1.0)
			"Sonbahar":
				color = Color(1.0,0.65+0.15*(1.0-seasonal_progress),0.28,1.0-seasonal_progress*0.50)
			"Kış":
				color = Color(0.72,0.77,0.80,0.18 if i % 3 == 0 else 0.76)
		# Seasonal colors blend across roughly 15 in-game days.
		var previous: Color = color
		match season:
			"İlkbahar": previous = Color(0.72,0.77,0.80,0.76)
			"Yaz": previous = Color(0.74,1.0,0.71,1.0)
			"Sonbahar": previous = Color(0.92,1.0,0.91,1.0)
			"Kış": previous = Color(1.0,0.65,0.28,0.50)
		var seasonal_blend: float = clampf(seasonal_progress*6.0,0.0,1.0)
		color = previous.lerp(color,seasonal_blend)
		if snow_cover > 0.10:
			color = color.lerp(Color(0.89,0.94,0.98,1.0),snow_cover * 0.60)
		tree.modulate = color
		# No per-tree tween allocations. Slight oscillation around the sprite's foot.
		if tree.get_child_count() > 0:
			var crown: Node = tree.get_child(0)
			if crown is Sprite2D:
				var phase: float = float(i) * 0.8
				(crown as Sprite2D).rotation = sin(real_clock * (1.2+wind*3.0) + phase) * wind * 0.055
	queue_redraw()

func _draw() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 156123
	var autumn: bool = season == "Sonbahar"
	var spring: bool = season == "İlkbahar"
	var summer: bool = season == "Yaz"
	var cold: bool = season == "Kış"
	var season_progress: float = float(posmod(day_number-1,90))/90.0
	for i in range(380):
		var x: float = rng.randf_range(100.0,2390.0)
		var y: float = rng.randf_range(90.0,1560.0)
		# Wildflower patches grow in spring, lush grasses peak in summer.
		if spring and snow_cover < 0.3 and (i % 4 < int(1.0+season_progress*3.0)):
			var petal: Color = Color("eec0d4") if i%3 == 0 else Color("eedc80")
			draw_circle(Vector2(x,y),2.3+season_progress*1.5,petal)
			draw_line(Vector2(x,y+2),Vector2(x,y+8),Color("4c8b47"),1.5)
		elif summer and i % 2 == 0:
			draw_line(Vector2(x,y),Vector2(x+3,y-5-rng.randf_range(0,5)),Color("639351"),2.0)
		elif autumn and i % 3 == 0:
			draw_rect(Rect2(x,y,4.0,3.0),Color("aa7937") if i%2 else Color("b85628"))
		elif cold and snow_cover > 0.1 and i % 3 == 0:
			draw_rect(Rect2(x,y,5.0,3.0),Color(0.9,0.95,1.0,snow_cover))
	if cold:
		# Sparse deciduous trees show exposed trunks and limbs.
		for i in range(trees.size()):
			if i % 3 != 0:
				continue
			var trunk: Node2D = trees[i]
			if not is_instance_valid(trunk):
				continue
			var base: Vector2 = trunk.position
			var tall: float = 25.0 + 18.0 * float(i % 5) / 4.0
			draw_line(base,base+Vector2(0,-tall),Color("634737"),4.0,false)
			draw_line(base+Vector2(0,-tall*0.65),base+Vector2(-15,-tall*1.05),Color("634737"),2.0,false)
			draw_line(base+Vector2(0,-tall*0.77),base+Vector2(13,-tall*1.20),Color("70503a"),2.0,false)
			if snow_cover > 0.1:
				draw_line(base+Vector2(-15,-tall*1.05),base+Vector2(-5,-tall*0.86),Color(0.88,0.94,1.0,snow_cover),2.0,false)
	if autumn:
		var leaf_count: int = int(30+wind*115.0+season_progress*45.0)
		var drift: Vector2 = Vector2(cos(wind_direction),sin(wind_direction)) * (20.0+80.0*wind)
		for i in range(leaf_count):
			var seed_x: float = rng.randf_range(20,2450)
			var seed_y: float = rng.randf_range(10,1550)
			var p: Vector2 = Vector2(
				fposmod(seed_x+real_clock*drift.x*0.7,2496.0),
				fposmod(seed_y+real_clock*(24.0+wind*42.0)+drift.y*real_clock*0.4,1664.0))
			var c: Color = Color("cc8137") if i % 3 == 0 else (Color("b84f20") if i%3 == 1 else Color("d4ba55"))
			draw_rect(Rect2(p,Vector2(4.0,3.0)),c)
