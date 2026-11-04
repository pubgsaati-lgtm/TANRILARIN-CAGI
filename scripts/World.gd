extends Node2D
class_name CagiWorld
const DECOR := preload("res://scripts/VillageDecor.gd")
const DAY_NIGHT := preload("res://scripts/DayNightController.gd")
const FOLIAGE := preload("res://scripts/FoliageManager.gd")
const COTTAGE := preload("res://scripts/CottageExterior.gd")
const MAIN_VISUALS := preload("res://scripts/visual/MainVisuals.gd")
const STAGE_VISUAL := preload("res://scripts/visual/StageVisual.gd")
const STAGE_POSITION := Vector2(1250,780)
const MAIN_GROUND := preload("res://scripts/visual/MainGround.gd")
const COTTAGE_SITE := Vector2(1518,1163)
# Village bench positions remain visual; NPCs only sit if navigable and unreserved.
const PARK_CENTER := Vector2(950,1040)
const PARK_SEATS: Array[Vector2] = [Vector2(900,1080),Vector2(1030,1080),Vector2(1170,1050),Vector2(1260,1050),Vector2(1350,1050),Vector2(1170,1160),Vector2(1260,1160),Vector2(1350,1160)]
const PUBLIC_SEATS: Array[Vector2] = [
	Vector2(900,1080),Vector2(1030,1080),
	Vector2(1050,807),Vector2(1530,806),
	Vector2(1170,1050),Vector2(1260,1050),Vector2(1350,1050),
	Vector2(1170,1160),Vector2(1260,1160),Vector2(1350,1160)
]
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
	"Terzi": Vector2(1950, 591),
	"Tüccar": MARKET,
	"Şifacı": Vector2(1536, 940),
	"Marangoz": Vector2(630, 1160),
	"Avcı": Vector2(330, 430),
	"Fırıncı": Vector2(1598, 530),
	"Balıkçı": Vector2(2260, 1330)
}

# Small produce displays in the merchant yard, away from the road and doorway.
const MARKET_DISPLAYS: Array[Vector2] = [Vector2(2045,600),Vector2(2103,600),Vector2(2161,600)]
var prop_footprints: Array[Rect2] = [Rect2(1456,802,38,28)]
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
var native_house_positions: Array[Vector2] = []
var region_id: String = "karakuyu"
var property_footprints: Array[Rect2] = []
var world_size := Vector2(2496,1664)
var blueprint = preload("res://scripts/life/WorldBlueprint.gd").new()
var saved_home_positions: Variant = null
var painterly_ground: Node2D
var surface_sun: DirectionalLight2D
var authored_visual_overrides: Dictionary = {}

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
	blueprint.load_config("res://content/living/world.json")
	if saved_home_positions is Dictionary:
		for identifier in saved_home_positions:
			if int(identifier)<home_positions.size(): home_positions[int(identifier)] = saved_home_positions[identifier]
	else:
		for profile in blueprint.region(region_id).get("npcs",[]):
			if int(profile.id)<home_positions.size(): home_positions[int(profile.id)] = Vector2(profile.x,profile.y)
		for home in blueprint.region(region_id).get("homes",[]):
			if int(home.id)<home_positions.size(): home_positions[int(home.id)] = Vector2(home.x,home.y)
	painterly_ground = MAIN_GROUND.new()
	painterly_ground.name = "PainterlyGround"
	painterly_ground.extent = world_size
	painterly_ground.replace_legacy_roads = preload("res://scripts/life/WorldEditor.gd").use_custom_roads(region_id)
	painterly_ground.modulate = Color(blueprint.region(region_id).get("ground","#ffffff"))
	add_child(painterly_ground)
	if region_id=="karakuyu":
		var garden = preload("res://scripts/life/VillagePark.gd").new()
		garden.position = Vector2(1260,1100)
		painterly_ground.add_child(garden)
	surface_sun = DirectionalLight2D.new()
	surface_sun.name = "SurfaceSun"
	surface_sun.energy = 0.28
	surface_sun.color = Color("#fff2d9")
	surface_sun.rotation = -0.6
	add_child(surface_sun)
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
	var authoring: Dictionary = preload("res://scripts/life/WorldEditor.gd").read_document()
	authored_visual_overrides = authoring.get("visual_overrides",{}).get(region_id,{})
	for index in range(home_positions.size()):
		home_positions[index] = preload("res://scripts/life/WorldEditor.gd").authored_position(authoring,region_id,"home_positions",str(index),home_positions[index])
	native_house_positions.clear()
	for index in range(HOUSES.size()):
		var h: Array = HOUSES[index]
		var original := Vector2(float(h[1]),float(h[2]))
		var position: Vector2 = preload("res://scripts/life/WorldEditor.gd").authored_position(authoring,region_id,"native_positions","legacy_"+str(index),original)
		native_house_positions.append(position)
		add_object("res://assets/objects/house_%d.png" % int(h[3]),position,0.0,str(h[0]),"native.legacy_"+str(index))
		add_collision(position+Vector2(0,-17),Vector2(102,34))
	# Ten independent residential buildings. Each citizen owns a unique doorway.
	if region_id=="karakuyu":
		var mill := Node2D.new()
		mill.name="VillageWatermill"
		mill.position=Vector2(2100,1240)
		var mill_sprite := Sprite2D.new()
		mill_sprite.texture=load(_visual_asset("decor.watermill","res://assets/visual/village/watermill.png"))
		mill_sprite.scale=Vector2.ONE*(190.0/mill_sprite.texture.get_width())
		mill_sprite.offset=Vector2(0,-mill_sprite.texture.get_height()*0.5)
		mill_sprite.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
		mill.add_child(mill_sprite)
		depth_root.add_child(mill)
		roof_objects.append(mill)
		prop_footprints.append(Rect2(2025,1202,150,40))
	for i in range(home_positions.size()):
		var home_pos: Vector2 = home_positions[i]
		var style: int = (i+ (2 if region_id=="sile" else 0))%5
		for home in blueprint.region(region_id).get("homes",[]):
			if int(home.id)==i: style = int(home.style)
		add_object("res://assets/objects/house_%d.png" % style, home_pos, 0.0, "", "home."+str(i))
		add_collision(home_pos + Vector2(0, -17), Vector2(98, 34))
	for display_position in MARKET_DISPLAYS:
		prop_footprints.append(Rect2(display_position+Vector2(-20,-16),Vector2(40,16)))
	for footprint in prop_footprints:
		add_collision(footprint.get_center(),footprint.size)
	_build_navigation()
	var rng := RandomNumberGenerator.new()
	rng.seed = 516771
	# Woods are placed outside the central square and major footpaths.
	for i in range(122):
		var x := rng.randf_range(85.0, 2430.0)
		var y := rng.randf_range(115.0, 1550.0)
		if preload("res://scripts/life/WorldSites.gd").CEMETERY.grow(45).has_point(Vector2(x,y)): continue
		if Rect2(2110,1190,300,260).has_point(Vector2(x,y)): continue
		# Let the social garden stay clear of random procedural forest trees.
		if region_id=="karakuyu" and (Rect2(798,910,305,248).has_point(Vector2(x,y)) or Rect2(1120,980,300,240).has_point(Vector2(x,y))): continue
		if region_id=="karakuyu" and Rect2(1990,1070,250,240).has_point(Vector2(x,y)): continue
		if pow((x - 1260.0) / 445.0, 2.0) + pow((y - 810.0) / 350.0, 2.0) < 1.0: continue
		var beside_house := Vector2(x,y).distance_to(COTTAGE_SITE) < 145.0
		for building_at in native_house_positions:
			if building_at.distance_to(Vector2(x,y)) < 105.0:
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
		add_object("res://assets/objects/tree_%d.png" % rng.randi_range(0,4), Vector2(x,y), -1.0)
	_install_cc0_pixels()
	_install_public_benches()
	# Three visible trees on the lumberjack's job site.
	for i in range(3):
		add_object("res://assets/objects/tree_%d.png" % (i % 5),
			JOB_SITES["Oduncu"] + Vector2(54 + i*23, -13 + (i%2)*36), -1.0)
		harvest_trees.append(town_objects[town_objects.size()-1])
	add_object("res://assets/objects/stage.png", Vector2(1250, 780), -1.0)
	add_object("res://assets/objects/well.png", Vector2(1475, 830), -1.0, "", "decor.well")
	for index in range(MARKET_DISPLAYS.size()):
		add_object("res://assets/visual/props/market.png",MARKET_DISPLAYS[index],0.0,"","decor.market."+str(index))

	var lantern_positions: Array[Vector2] = [Vector2(1000, 800), Vector2(1530, 850), Vector2(1200, 1080), Vector2(1610, 615), Vector2(890, 640)]
	for index in range(lantern_positions.size()):
		var p: Vector2 = lantern_positions[index]
		var visual_id: String = "decor.lantern."+str(index)
		if _visual_hidden(visual_id): continue
		add_object("res://assets/objects/lantern.png",p,0.0,"",visual_id)
		var light := PointLight2D.new()
		MAIN_VISUALS.configure_lamp(light)
		light.energy = 0.9
		light.color = Color(1.0, 0.66, 0.35)
		light.position = p + Vector2(0, -28)
		add_child(light)
		lights.append(light)

	preload("res://scripts/life/WorldEditor.gd").apply_world(self)

func _install_public_benches() -> void:
	# Public rest spots do not create new collisions that might block old saves.
	for index in range(PUBLIC_SEATS.size()):
		if _visual_hidden("decor.bench."+str(index)): continue
		var at: Vector2 = PUBLIC_SEATS[index]
		if region_id!="karakuyu" and PARK_SEATS.has(at): continue
		var texture: Texture2D = load(_visual_asset("decor.bench."+str(index),"res://assets/visual/props/bench.png"))
		var cell := Vector2i(int(at.x/32),int(at.y/32))
		if nav_grid == null or not nav_grid.is_in_boundsv(cell) or nav_grid.is_point_solid(cell): continue
		var bench := Sprite2D.new()
		bench.name = "PublicRestBench"
		bench.texture = texture
		bench.scale = Vector2.ONE * minf(70.0/float(texture.get_width()),1.0)
		bench.position = at-Vector2(0,10)
		bench.offset = Vector2(0,float(texture.get_height())*0.30+10.0/bench.scale.y)
		bench.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		depth_root.add_child(bench)

func stage_speaker_position() -> Vector2:
	return STAGE_POSITION + STAGE_VISUAL.SPEAKER_OFFSET

func _visual_asset(identifier: String, fallback: String) -> String:
	var record: Dictionary = authored_visual_overrides.get(identifier,{})
	var desired: String = str(record.get("asset",""))
	return desired if desired.begins_with("res://assets/") and ResourceLoader.exists(desired) else fallback

func _visual_hidden(identifier: String) -> bool:
	return preload("res://scripts/life/WorldEditor.gd").removable_decor(identifier) and bool(authored_visual_overrides.get(identifier,{}).get("hidden",false))

func add_object(path: String, at: Vector2, zoffset: float, visual_kind: String = "", visual_id: String = "") -> void:
	if _visual_hidden(visual_id): return
	if path.ends_with("/stage.png"):
		town_objects.append(STAGE_VISUAL.install(self,depth_root,at))
		return
	var node := Node2D.new()
	node.position = at
	var s := Sprite2D.new()
	s.texture = load(path)
	s.offset = Vector2(0.0, -float(s.texture.get_height()) * 0.5)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if path.contains("/house_"):
		var variants := ["cottage","farm","cottage","merchant","farm"]
		var kind: String = variants[int(path.get_file().trim_prefix("house_").trim_suffix(".png")) % variants.size()]
		kind = {"Demirci":"forge","Han":"inn","Dokumaci":"merchant","Samanlik":"farm","Tapinak":"chapel"}.get(visual_kind,kind)
		var replacement: String = _visual_asset(visual_id,"") if not visual_id.is_empty() else ""
		if replacement.is_empty():
			MAIN_VISUALS.building(s,kind)
		else:
			s.texture = load(replacement)
			s.scale = Vector2.ONE*minf(144.0/float(s.texture.get_width()),160.0/float(s.texture.get_height()))
			s.offset = Vector2(0,-float(s.texture.get_height())*0.5)
			s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	elif path.ends_with("/well.png") or path.ends_with("/market.png"):
		var prop: String = path.get_file()
		s.texture = load(_visual_asset(visual_id,"res://assets/visual/props/"+prop))
		var width: float = {"well.png":65.0,"market.png":55.0}[prop]
		s.scale = Vector2.ONE*(width/s.texture.get_width())
		s.offset = Vector2(0,-float(s.texture.get_height())*0.5)
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	elif path.contains("/tree_") or path.ends_with("/lantern.png"):
		var original_size: Vector2 = s.texture.get_size()
		var tree_default := "res://assets/packs/village-refresh/oak.png"
		s.texture = load(_visual_asset(visual_id,tree_default if path.contains("/tree_") else "res://assets/visual/props/lantern.png"))
		var ratio: float = minf(original_size.x/s.texture.get_width(),original_size.y/s.texture.get_height())
		if path.contains("/tree_") and _visual_asset(visual_id,tree_default)==tree_default:
			ratio=(175.0+float(posmod(int(at.x+at.y),40)))/s.texture.get_height()
		s.scale = Vector2.ONE*ratio
		s.offset = Vector2(0,-float(s.texture.get_height())*0.5)
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	node.add_child(s)
	if path.contains("/house_"):
		MAIN_VISUALS.occluder(node,Rect2(-48,-30,96,30))
	depth_root.add_child(node)
	town_objects.append(node)
	if path.contains("/house_"):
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
	surface_sun.energy = 0.06 + float(sun["daylight"]) * 0.22
	surface_sun.rotation = lerpf(-0.9,0.9,clampf((hour-6.0)/14.0,0,1))
	for lamp in lights:
		lamp.enabled = darkness > 0.02
		lamp.energy = 0.15 + darkness * (1.25 + clouds * 0.16)
	var snow_depth: float = float(state.get("snow_cover",0.0))
	var wet_roof: float = float(state.get("wetness",0.0))
	painterly_ground.apply_environment(wet_roof,snow_depth,season)
	for building in roof_objects:
		if not is_instance_valid(building):
			continue
		var roof_tint: Color = Color(blueprint.region(region_id).get("roof","#ffffff")).lerp(Color(0.55,0.59,0.62),wet_roof*0.40)
		building.modulate = roof_tint.lerp(Color(0.90,0.95,1.0),snow_depth*0.76)
	decoration.call("set_surface_state",wet_roof,snow_depth,season)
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
	caption.text = owner_name
	caption.position = home_positions[home_id] + Vector2(-50,-135)
	caption.add_theme_font_size_override("font_size", 12)
	caption.add_theme_color_override("font_color", Color("ead3a5"))
	caption.add_theme_color_override("font_shadow_color", Color("171a17"))
	caption.z_index = 3
	caption.add_to_group("world_captions")
	caption.set_meta("anchor",home_positions[home_id])
	caption.hide()
	depth_root.add_child(caption)

func _build_navigation() -> void:
	# A 32px walk grid blocks the feet of buildings, not their roofs.
	nav_grid = AStarGrid2D.new()
	nav_grid.region = Rect2i(0,0,int(world_size.x/32),int(world_size.y/32))
	nav_grid.cell_size = Vector2(32,32)
	nav_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	nav_grid.update()
	var blocking: Array[Rect2] = []
	blocking.append_array(property_footprints)
	blocking.append_array(prop_footprints)
	for fence in get_meta("cemetery_barriers",[]): blocking.append(fence.grow(12.0))
	if is_instance_valid(player_cottage):
		blocking.append(Rect2(player_cottage.position+COTTAGE.FOOTPRINT.position,COTTAGE.FOOTPRINT.size))
	for center in native_house_positions:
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
	# Reapply authored narrow barriers whenever another service rebuilds AStar.
	preload("res://scripts/life/CollisionStrokes.gd").mark_navigation(nav_grid,get_meta("toolkit_collision_paths",[]))

func find_route(from: Vector2, to: Vector2) -> PackedVector2Array:
	var a: Vector2i = Vector2i(clampi(int(from.x/32),0,int(world_size.x/32)-1),clampi(int(from.y/32),0,int(world_size.y/32)-1))
	var b: Vector2i = Vector2i(clampi(int(to.x/32),0,int(world_size.x/32)-1),clampi(int(to.y/32),0,int(world_size.y/32)-1))
	if nav_grid == null or nav_grid.is_point_solid(a) or nav_grid.is_point_solid(b):
		return PackedVector2Array()
	return nav_grid.get_point_path(a,b)

## Decorative positions retained; replace unrelated tiny icons with real plant PNGs.
func _install_cc0_pixels() -> void:
	var sheet: Texture2D = load("res://assets/visual/props/plant.png")
	if sheet == null:
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 244995
	for i in range(95):
		var pos: Vector2 = Vector2(rng.randf_range(90,2390),rng.randf_range(70,1560))
		if preload("res://scripts/life/WorldSites.gd").CEMETERY.grow(20).has_point(pos): continue
		if Rect2(2110,1190,300,260).has_point(pos): continue
		if Rect2(1420,1330,310,215).has_point(pos) or Rect2(1770,1430,252,155).has_point(pos): continue
		if pos.distance_to(Vector2(1260,900)) < 230:
			continue
		var sprite: Sprite2D = Sprite2D.new()
		sprite.texture = sheet
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		sprite.scale = Vector2.ONE*(28.0/float(sheet.get_height()))
		sprite.offset = Vector2(0,-float(sheet.get_height())*0.5)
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

func public_seats() -> Array[Vector2]:
	var result: Array[Vector2] = []
	for index in range(PUBLIC_SEATS.size()):
		if _visual_hidden("decor.bench."+str(index)): continue
		var at: Vector2 = PUBLIC_SEATS[index]
		if region_id!="karakuyu" and PARK_SEATS.has(at): continue
		result.append(at)
	return result

# Extra immigrants can join the park without sharing a seated chair.
func park_standing_spot(identifier: int) -> Vector2:
	var index: int = maxi(0,identifier-10)
	# Deterministic spaced rows keep waiting immigrants apart from occupied benches,
	# instead of stacking them at the same market target.
	var candidate := Vector2(1130+posmod(index,6)*48,1240+int(index/6)*48)
	if nav_grid!=null:
		var cell := Vector2i(int(candidate.x/32.0),int(candidate.y/32.0))
		if nav_grid.is_in_boundsv(cell) and not nav_grid.is_point_solid(cell):
			return candidate
	return market_spot(identifier)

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
