extends Node2D
class_name CagiWorld
const DECOR := preload("res://scripts/VillageDecor.gd")
const PAINTERLY_LANDSCAPE := preload("res://scripts/graphics/PainterlyLandscape.gd")
const PAINTERLY_MATERIALS := preload("res://scripts/graphics/PainterlyMaterials.gd")
const DAY_NIGHT := preload("res://scripts/DayNightController.gd")
const FOLIAGE := preload("res://scripts/FoliageManager.gd")
const COTTAGE := preload("res://scripts/CottageExterior.gd")
const COTTAGE_SITE := Vector2(1518,1163)
var player_cottage: Node2D
## Visible landscape and non-destructive collision footprints.
const HOUSES = [
	["Ev", 610, 514, 0], ["Demirci", 920, 428, 1],
	["Han", 1605, 494, 2], ["Dokumaci", 1950, 560, 3],
	["Samanlik", 552, 1105, 4], ["Ev", 930, 1210, 1],
	["Tapinak", 1710, 1182, 0], ["Ev", 2050, 1096, 2]
]
const HOMES: Array = [
	Vector2(550, 722), Vector2(752, 711), Vector2(958, 711),
	Vector2(1665, 742), Vector2(1880, 832),
	Vector2(518, 1392), Vector2(757, 1422), Vector2(1004, 1430),
	Vector2(1760, 1425), Vector2(2015, 1432)
]
const MARKET := Vector2(1355, 1004)
const JOB_SITES: Dictionary = {
	"Oduncu": Vector2(2154, 388),
	"Çiftçi": Vector2(1500, 1450),
	"Demirci": Vector2(922, 460),
	"Dokumacı": Vector2(1950, 591),
	"Tüccar": MARKET,
	"Şifacı": Vector2(1536, 940),
	"Marangoz": Vector2(630, 1160),
	"Avcı": Vector2(330, 430),
	"Fırıncı": Vector2(1598, 530),
	"Balıkçı": Vector2(2260, 1330)
}

var nav_grid: AStarGrid2D
var decoration: Node2D
var foliage: Node2D
var depth_root: Node2D
var player
var town_objects: Array = []
var lights: Array = []
var altar_node: Node2D
var meeting_node: Node2D
var harvest_trees: Array[Node2D] = []
var roof_objects: Array[Node2D] = []
var chop_count: int = 0
var home_positions: Array = HOMES.duplicate()
var region_id: String = "karakuyu"
var property_footprints: Array[Rect2] = []
var world_size := Vector2(2496,1664)
var painterly_ground: Sprite2D
var home_nameplates: Array[Label] = []

func _process(_delta: float) -> void:
	# Contextual labels prevent the permanent overlapping text cloud over the village.
	if depth_root == null:
		return
	var actor: Node2D = depth_root.get_node_or_null("Kurucu") as Node2D
	for sign in home_nameplates:
		if not is_instance_valid(sign):
			continue
		sign.visible = actor != null and sign.position.distance_to(actor.position) < 245.0


func _draw() -> void:
	if world_size.x <= 2496: return
	draw_rect(Rect2(2496,0,world_size.x-2496,1664),Color("505a35"))
	draw_rect(Rect2(2496,950,world_size.x-2496,75),Color("947b51"))
	for column in range(3):
		draw_rect(Rect2(2665+column*230,330,45,1170),Color("947b51"))
		for row in range(2):
			draw_rect(Rect2(2620+column*230,560+row*550,160,170),Color("7c8054"),false,3)
	for index in range(35):
		var location := Vector2(2530+(index*97)%720,80+(index*41)%200)
		draw_circle(location,18,Color("34482d"))
		draw_line(location,location+Vector2(0,24),Color("61472c"),4)

func configure_region(definition: Dictionary) -> void:
	region_id = definition.get("id","karakuyu")
	home_positions = HOMES.duplicate()
	if region_id != "karakuyu":
		home_positions = [Vector2(630,820),Vector2(840,820),Vector2(1060,720),Vector2(1640,920),Vector2(1830,1320),Vector2(970,1320)]

func _ready() -> void:
	var grass := Sprite2D.new()
	grass.texture = load("res://assets/terrain/karakuyu_ground.png")
	grass.centered = false
	grass.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	PAINTERLY_MATERIALS.connect_ground(grass)
	painterly_ground = grass
	add_child(grass)
	var ground_dressing := PAINTERLY_LANDSCAPE.new()
	ground_dressing.name = "PainterlyLandscape"
	add_child(ground_dressing)
	decoration = DECOR.new()
	add_child(decoration)
	foliage = FOLIAGE.new()
	add_child(foliage)
	var modulator := CanvasModulate.new()
	modulator.name = "WorldColor"
	modulator.color = Color(1, 1, 1)
	add_child(modulator)
	depth_root = Node2D.new()
	depth_root.name = "YSortedActorsAndProps"
	depth_root.y_sort_enabled = true
	add_child(depth_root)
	for h in HOUSES:
		var facade: String = "res://assets/graphics/painterly/house_%d.png" % int(h[3])
		match str(h[0]):
			"Demirci":
				facade = "res://assets/graphics/painterly/forge_3q.png"
			"Han":
				facade = "res://assets/graphics/painterly/inn_3q.png"
			"Tapinak":
				facade = "res://assets/graphics/painterly/temple_3q.png"
		add_object(facade, Vector2(float(h[1]), float(h[2])), 0.0)
		add_collision(Vector2(float(h[1]), float(h[2]) - 17), Vector2(102, 34))
	# Ten independent residential buildings. Each citizen owns a unique doorway.
	for i in range(home_positions.size()):
		var home_pos: Vector2 = home_positions[i]
		add_object("res://assets/graphics/painterly/house_%d.png" % (i % 5), home_pos, 0.0)
		add_collision(home_pos + Vector2(0, -17), Vector2(98, 34))
	_build_navigation()
	var rng := RandomNumberGenerator.new()
	rng.seed = 516771
	# Woods are placed outside the central square and major footpaths.
	for i in range(122):
		var x := rng.randf_range(85.0, 2430.0)
		var y := rng.randf_range(115.0, 1550.0)
		if preload("res://scripts/life/WorldSites.gd").CEMETERY.grow(45).has_point(Vector2(x,y)): continue
		if pow((x - 1260.0) / 445.0, 2.0) + pow((y - 810.0) / 350.0, 2.0) < 1.0: continue
		var beside_house := Vector2(x,y).distance_to(COTTAGE_SITE) < 145.0
		for h in HOUSES:
			if Vector2(float(h[1]),float(h[2])).distance_to(Vector2(x,y)) < 105.0:
				beside_house = true
		for home_pos in home_positions:
			if home_pos.distance_to(Vector2(x, y)) < 125.0:
				beside_house = true
				break
		for site in JOB_SITES.values():
			if (site as Vector2).distance_to(Vector2(x,y)) < 92.0:
				beside_house = true
				break
		if beside_house: continue
		add_object("res://assets/graphics/painterly/tree_%d.png" % rng.randi_range(0,2), Vector2(x,y), -1.0)
	_install_cc0_pixels()
	# Three visible trees on the lumberjack's job site.
	for i in range(3):
		add_object("res://assets/graphics/painterly/tree_%d.png" % (i % 3),
			JOB_SITES["Oduncu"] + Vector2(54 + i*23, -13 + (i%2)*36), -1.0)
		harvest_trees.append(town_objects[town_objects.size()-1])
	add_object("res://assets/graphics/painterly/village_podium.png", Vector2(1250, 780), -1.0)
	add_object("res://assets/objects/well.png", Vector2(1475, 830), -1.0)
	for p in [Vector2(1000, 800), Vector2(1530, 850), Vector2(1200, 1080), Vector2(1610, 615), Vector2(890, 640)]:
		add_object("res://assets/objects/lantern.png", p, 0.0)
		var light := PointLight2D.new()
		light.texture = load("res://assets/terrain/light_glow.png")
		light.texture_scale = 4.0
		light.energy = 0.9
		light.color = Color(1.0, 0.66, 0.35)
		light.position = p + Vector2(0, -28)
		add_child(light)
		lights.append(light)

func add_object(path: String, at: Vector2, zoffset: float) -> void:
	var node := Node2D.new()
	node.position = at
	var s := Sprite2D.new()
	s.texture = load(path)
	s.offset = Vector2(0.0, -float(s.texture.get_height()) * 0.5)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if path.contains("/graphics/painterly/"):
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if path.contains("/house_"):
			s.scale = Vector2(0.85, 0.85)
			s.material = PAINTERLY_MATERIALS.house_material()
		elif path.contains("_3q.png"):
			s.scale = Vector2(0.73, 0.73)
			s.material = PAINTERLY_MATERIALS.house_material()
		elif path.contains("/tree_"):
			s.scale = Vector2(0.78, 0.78)
		elif path.contains("/village_podium.png"):
			s.scale = Vector2(0.78, 0.78)
	node.add_child(s)
	depth_root.add_child(node)
	town_objects.append(node)
	if path.contains("/house_") or path.contains("_3q.png"):
		roof_objects.append(node)
	if path.contains("/tree_") and foliage != null:
		foliage.call("register_tree",node)

func add_collision(at: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position = at
	body.collision_layer = 2
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	body.add_child(shape)
	add_child(body)

func show_cottage(at: Vector2) -> Node2D:
	if is_instance_valid(player_cottage): return player_cottage
	player_cottage = COTTAGE.new()
	player_cottage.position = at
	depth_root.add_child(player_cottage)
	town_objects.append(player_cottage)
	roof_objects.append(player_cottage)
	lights.append(player_cottage.lamp)
	_build_navigation()
	return player_cottage

func hide_cottage() -> void:
	if is_instance_valid(player_cottage):
		lights.erase(player_cottage.lamp)
		roof_objects.erase(player_cottage)
		town_objects.erase(player_cottage)
		player_cottage.queue_free()
	player_cottage = null
	_build_navigation()

func apply_environment(hour: float, day: int, season: String, state: Dictionary) -> void:
	var clouds: float = float(state.get("clouds",0.0))
	var sun: Dictionary = DAY_NIGHT.sample(hour,season,clouds)
	var tint: Color = sun["tint"]
	get_node("WorldColor").color = tint
	var darkness: float = float(sun["lamps"])
	for lamp in lights:
		lamp.enabled = darkness > 0.02
		lamp.energy = 0.15 + darkness * (1.25 + clouds * 0.16)
	var snow_depth: float = float(state.get("snow_cover",0.0))
	var wet_roof: float = float(state.get("wetness",0.0))
	PAINTERLY_MATERIALS.set_weather(painterly_ground,wet_roof,float(state.get("snow_cover",0.0)))
	for building in roof_objects:
		if not is_instance_valid(building):
			continue
		var roof_tint: Color = Color.WHITE.lerp(Color(0.55,0.59,0.62),wet_roof*0.40)
		building.modulate = roof_tint.lerp(Color(0.90,0.95,1.0),snow_depth*0.76)
		if building.get_child_count() > 0 and building.get_child(0) is Sprite2D:
			var painted: Sprite2D = building.get_child(0)
			if painted.material is ShaderMaterial:
				painted.material.set_shader_parameter("wetness",wet_roof)
				painted.material.set_shader_parameter("snow_cover",snow_depth)
		if building is CanvasItem and building.material is ShaderMaterial:
			building.material.set_shader_parameter("wetness",wet_roof)
			building.material.set_shader_parameter("snow_cover",snow_depth)
	decoration.call("set_surface_state",wet_roof,snow_depth,season)
	decoration.call("set_night_factor",darkness)
	foliage.call("set_environment",day,season,
		float(state.get("wind",0.0)),float(state.get("wind_direction",0.0)),
		float(state.get("snow_cover",0.0)))

func set_lighting(hour: float, winter: bool) -> void:
	# Legacy API retained for Godot V0.4 scenes/tests.
	apply_environment(hour,1,"Kış" if winter else "Yaz",{})

func show_meeting_circle() -> void:
	if meeting_node != null:
		return
	meeting_node = Node2D.new()
	meeting_node.position = Vector2(1285, 1075)
	depth_root.add_child(meeting_node)
	var ground: Polygon2D = Polygon2D.new()
	ground.polygon = PackedVector2Array([Vector2(-70,-13),Vector2(62,-13),Vector2(85,17),Vector2(58,38),Vector2(-66,38),Vector2(-83,10)])
	ground.color = Color("51432d")
	meeting_node.add_child(ground)
	for i in range(7):
		var plank: Polygon2D = Polygon2D.new()
		var xx: float = -60.0 + float(i)*19.0
		plank.polygon = PackedVector2Array([Vector2(xx,-6),Vector2(xx+13,-6),Vector2(xx+15,31),Vector2(xx,31)])
		plank.color = Color("806044") if i%2 else Color("a27b51")
		meeting_node.add_child(plank)
	var fire: PointLight2D = PointLight2D.new()
	fire.texture = load("res://assets/terrain/light_glow.png")
	fire.color = Color(1,0.58,0.19)
	fire.energy = 0.7
	fire.texture_scale = 1.8
	fire.position = Vector2.ZERO
	meeting_node.add_child(fire)

func hide_meeting_circle() -> void:
	if meeting_node != null:
		meeting_node.queue_free()
		meeting_node = null

func show_altar() -> void:
	if altar_node == null:
		add_object("res://assets/objects/altar.png", Vector2(1250, 1032), -1.0)
		altar_node = town_objects[town_objects.size() - 1]

func hide_altar() -> void:
	if altar_node != null:
		town_objects.erase(altar_node)
		altar_node.queue_free()
		altar_node = null


func label_home(home_id: int, owner_name: String) -> void:
	var caption: Label = Label.new()
	caption.text = "%s · Ev" % owner_name
	caption.position = home_positions[home_id] + Vector2(-43,-102)
	caption.size = Vector2(90,24)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.visible = false
	caption.add_theme_font_size_override("font_size", 12)
	caption.add_theme_color_override("font_color", Color("ead3a5"))
	caption.add_theme_color_override("font_shadow_color", Color("171a17"))
	caption.z_index = 3
	caption.add_theme_color_override("font_outline_color",Color("12181a"))
	caption.add_theme_constant_override("outline_size",3)
	depth_root.add_child(caption)
	home_nameplates.append(caption)

func _build_navigation() -> void:
	# A 32px walk grid blocks the feet of buildings, not their roofs.
	nav_grid = AStarGrid2D.new()
	nav_grid.region = Rect2i(0,0,int(world_size.x/32),int(world_size.y/32))
	nav_grid.cell_size = Vector2(32,32)
	nav_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	nav_grid.update()
	var blocking: Array[Rect2] = []
	blocking.append_array(property_footprints)
	if is_instance_valid(player_cottage):
		blocking.append(Rect2(player_cottage.position+COTTAGE.FOOTPRINT.position,COTTAGE.FOOTPRINT.size))
	for house_data in HOUSES:
		var center: Vector2 = Vector2(float(house_data[1]),float(house_data[2]))
		blocking.append(Rect2(center + Vector2(-55,-44),Vector2(110,48)))
	for home_pos in home_positions:
		blocking.append(Rect2(home_pos + Vector2(-54,-44),Vector2(108,48)))
	for yy in range(nav_grid.region.size.y):
		for xx in range(nav_grid.region.size.x):
			var probe: Vector2 = Vector2(float(xx*32+16),float(yy*32+16))
			for block in blocking:
				if block.has_point(probe):
					nav_grid.set_point_solid(Vector2i(xx,yy),true)
					break

func find_route(from: Vector2, to: Vector2) -> PackedVector2Array:
	var a: Vector2i = Vector2i(clampi(int(from.x/32),0,int(world_size.x/32)-1),clampi(int(from.y/32),0,int(world_size.y/32)-1))
	var b: Vector2i = Vector2i(clampi(int(to.x/32),0,int(world_size.x/32)-1),clampi(int(to.y/32),0,int(world_size.y/32)-1))
	if nav_grid == null or nav_grid.is_point_solid(a) or nav_grid.is_point_solid(b):
		return PackedVector2Array()
	return nav_grid.get_point_path(a,b)

## Genuine Kenney Tiny Town 16x16 CC0 sheet; props match current pixel scale.
func _install_cc0_pixels() -> void:
	var sheet: Texture2D = load("res://assets/packs/kenney_tiny_town_tilemap.png")
	if sheet == null:
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 244995
	var available: Array[Vector2i] = [Vector2i(2,0),Vector2i(3,0),Vector2i(1,1),Vector2i(3,1),Vector2i(7,1),Vector2i(8,1),Vector2i(5,2),Vector2i(6,2)]
	for i in range(95):
		var pos: Vector2 = Vector2(rng.randf_range(90,2390),rng.randf_range(70,1560))
		if preload("res://scripts/life/WorldSites.gd").CEMETERY.grow(20).has_point(pos): continue
		if pos.distance_to(Vector2(1260,900)) < 230:
			continue
		var which: Vector2i = available[i % available.size()]
		var tile: AtlasTexture = AtlasTexture.new()
		tile.atlas = sheet
		tile.region = Rect2(float(which.x*17),float(which.y*17),16,16)
		var sprite: Sprite2D = Sprite2D.new()
		sprite.texture = tile
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.scale = Vector2(2,2)
		sprite.position = pos
		sprite.modulate = Color(0.74,0.77,0.67,0.95)
		depth_root.add_child(sprite)
		town_objects.append(sprite)

func home_door(home_id: int) -> Vector2:
	return home_positions[posmod(home_id, home_positions.size())] + Vector2(0, 30)

func work_site(job: String) -> Vector2:
	return JOB_SITES.get(job, MARKET)

func market_spot(npc_id: int) -> Vector2:
	return MARKET + Vector2((npc_id % 5 - 2) * 30, int(npc_id / 5) * 34)

func announce_work(job: String, position_on_map: Vector2) -> void:
	if job == "Oduncu" and not harvest_trees.is_empty():
		chop_count += 1
		if chop_count % 5 == 0:
			var current_tree: Node2D = harvest_trees[int(chop_count / 5 - 1) % harvest_trees.size()]
			var cutting: Tween = create_tween()
			cutting.tween_property(current_tree,"modulate:a",0.08,0.65)
			cutting.tween_interval(23.0)
			cutting.tween_property(current_tree,"modulate:a",1.0,1.2)
	var message: String = "ÇAT!" if job == "Oduncu" else ("TAK!" if job in ["Demirci","Marangoz"] else "ÇALIŞIYOR")
	var label: Label = Label.new()
	label.text = message
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", Color("e1c48e"))
	label.add_theme_color_override("font_shadow_color", Color("1c1714"))
	label.position = position_on_map + Vector2(-32, -74)
	depth_root.add_child(label)
	var tw: Tween = create_tween()
	tw.tween_property(label, "position:y", label.position.y - 25.0, 1.4)
	tw.parallel().tween_property(label, "modulate:a", 0.0, 1.4)
	tw.tween_callback(label.queue_free)
