extends Node2D

const FOOTPRINT := Rect2(-82,-46,164,46)
const PAINTERLY := preload("res://scripts/graphics/PainterlyExteriorPass.gd")
const INK := Color("27282a")
const WOOD := Color("514034")
const PBR_STONE := preload("res://assets/graphics/materials/stone_albedo_ao.png")
const HD_COTTAGE := preload("res://assets/graphics/painterly/house_2.png")
const HD_SHRINE := preload("res://assets/graphics/painterly/temple_3q.png")
const HD_MATERIALS := preload("res://scripts/graphics/PainterlyMaterials.gd")
var lamp: PointLight2D
var building_kind := "house"

func _ready() -> void:
	material = HD_MATERIALS.house_material()
	set_meta("property_id","karakuyu.founder_home")
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var body := StaticBody2D.new()
	body.name = "Footprint"
	body.position = FOOTPRINT.get_center()
	body.collision_layer = 2
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = FOOTPRINT.size
	shape.shape = rectangle
	body.add_child(shape)
	add_child(body)
	lamp = PointLight2D.new()
	lamp.texture = preload("res://assets/terrain/light_glow.png")
	lamp.texture_scale = 1.8
	lamp.color = Color("ffbe71")
	lamp.energy = 0.55
	lamp.position = Vector2(30,-38)
	add_child(lamp)

func block(area: Rect2, color: Color) -> void:
	draw_rect(area,color)

func _draw() -> void:
	PAINTERLY.underlay(self)
	# PNG artist pass; the legacy hand-painted fallback below is deliberately kept.
	if HD_COTTAGE != null and HD_SHRINE != null:
		var shrine: bool = building_kind in ["mescit","tekke","dergah"]
		var art: Texture2D = HD_SHRINE if shrine else HD_COTTAGE
		draw_texture_rect(art,Rect2(-161,-270,322,270) if shrine else Rect2(-116,-207,232,203),false)
		return
	if building_kind == "village_house":
		block(Rect2(-114,-98,228,32),Color("b9a782"))
		for window_x in [-92,-48,38,82]:
			block(Rect2(window_x,-93,18,20),Color("6b9ca1"))
			block(Rect2(window_x+7,-93,3,20),WOOD)
	if building_kind == "dergah":
		block(Rect2(-115,-106,230,40),Color("81755c"))
		draw_colored_polygon(PackedVector2Array([Vector2(-126,-106),Vector2(0,-168),Vector2(126,-106)]),Color("4d5b4c"))
	if building_kind == "tekke":
		for side in [-1,1]:
			block(Rect2(side*100-22,-98,44,90),Color("b7a47d"))
			draw_colored_polygon(PackedVector2Array([Vector2(side*100-30,-98),Vector2(side*100,-135),Vector2(side*100+30,-98)]),Color("4b5c61"))
	block(Rect2(-97,-9,196,22),Color("24271f66"))
	block(Rect2(-87,-76,174,78),INK)
	block(Rect2(-81,-72,162,68),Color("b6a27b"))
	for row in range(5):
		for column in range(11):
			var stone := Rect2(-80+column*15,-46+row*9,13,7)
			block(stone,Color("8c8974") if (column+row)%3 else Color("a5a088"))
	# Real stone surface texture (keeps every window and doorway painted later).
	draw_texture_rect(PBR_STONE,Rect2(-81,-71,162,66),true,Color(1.0,1.0,1.0,0.48))
	block(Rect2(-82,-75,164,10),WOOD)
	for beam_x in [-81,-26,23,75]:
		block(Rect2(beam_x,-72,7,69),WOOD)
		block(Rect2(beam_x+1,-70,2,64),Color("735b40"))
	block(Rect2(-85,-6,170,8),Color("59574b"))
	for stone_x in range(-80,80,17): block(Rect2(stone_x,-5,14,4),Color("94917a"))
	block(Rect2(-23,-53,46,53),Color("352b27"))
	block(Rect2(-17,-48,34,48),Color("6b4b32"))
	for plank_x in range(-14,17,8):
		block(Rect2(plank_x,-46,5,44),Color("8a603c"))
		block(Rect2(plank_x,-44,2,40),Color("a47949"))
	block(Rect2(-17,-36,34,4),Color("4b3b2e"))
	block(Rect2(-17,-10,34,4),Color("4b3b2e"))
	block(Rect2(10,-26,4,5),Color("d1ad65"))
	block(Rect2(-25,1,50,6),Color("94907a"))
	block(Rect2(-29,7,58,5),Color("6e7161"))
	for window_x in [-64,38]:
		block(Rect2(window_x-5,-56,34,31),WOOD)
		block(Rect2(window_x,-53,24,23),Color("725938"))
		block(Rect2(window_x+2,-51,20,18),Color("dca45a"))
		block(Rect2(window_x+3,-50,7,16),Color("f1c67a"))
		block(Rect2(window_x+11,-53,3,24),WOOD)
		block(Rect2(window_x,-44,24,3),WOOD)
		block(Rect2(window_x-7,-27,38,5),Color("786448"))
		block(Rect2(window_x-9,-56,5,26),Color("545d4b"))
		block(Rect2(window_x+28,-56,5,26),Color("545d4b"))
	block(Rect2(48,-156,20,37),Color("484846"))
	for chimney_row in range(5):
		block(Rect2(50,-153+chimney_row*6,16,4),Color("85816e") if chimney_row%2 else Color("6e6c60"))
	block(Rect2(45,-160,26,6),Color("a39a7b"))
	block(Rect2(49,-158,18,3),Color("353738"))
	draw_colored_polygon(PackedVector2Array([Vector2(-98,-77),Vector2(-62,-136),Vector2(65,-136),Vector2(99,-77)]),INK)
	for row in range(10):
		var tile_y: float = -132+row*5
		var left: float = -60-row*3.3
		var right: float = 64+row*3.3
		block(Rect2(left,tile_y,right-left,5),Color("414c49"))
		for column in range(18):
			var tile_x: float = left+column*12+(6 if row%2 else 0)
			if tile_x+10 > right: break
			block(Rect2(tile_x,tile_y,10,4),[Color("56615a"),Color("687166"),Color("4c5955")][(column*7+row*3)%3])
			block(Rect2(tile_x+1,tile_y,8,1),Color("7c8270"))
	block(Rect2(-65,-139,135,5),Color("aaa080"))
	block(Rect2(-101,-82,204,7),Color("312d2a"))
	block(Rect2(-100,-82,202,2),Color("a89970"))
	for beam_x in [-78,-34,30,75]: block(Rect2(beam_x,-75,5,9),WOOD)
	block(Rect2(29,-59,3,12),WOOD)
	block(Rect2(25,-48,11,15),Color("362d26"))
	block(Rect2(28,-46,5,10),Color("f6c477"))
	for log_row in range(3):
		block(Rect2(-107,-7-log_row*6,22,5),Color("5c4330"))
		block(Rect2(-105,-6-log_row*6,4,3),Color("ab8455"))
	block(Rect2(86,-17,17,20),Color("654831"))
	block(Rect2(84,-18,21,4),Color("96744b"))
	for leaf_index in range(5):
		block(Rect2(86+leaf_index*3,-23-(leaf_index%2)*5,5,8),Color("6b7852"))
		block(Rect2(88+leaf_index*3,-24-(leaf_index%2)*5,2,2),Color("b7a173"))
	if building_kind in ["mescit","tekke"]:
		draw_circle(Vector2(0,-145),45,Color("698276"))
		block(Rect2(-47,-145,94,47),Color("698276"))
		draw_arc(Vector2(0,-196),8,0.3,5.0,18,Color("dec27c"),2)
		block(Rect2(70,-188,20,117),Color("b9ab8a"))
		draw_colored_polygon(PackedVector2Array([Vector2(66,-188),Vector2(80,-222),Vector2(94,-188)]),Color("46665d"))
		block(Rect2(65,-150,30,6),Color("d8cba4"))
	if building_kind in ["dergah","tekke","village_house"]:
		for column in [-74,74]: block(Rect2(column,-70,5,65),Color("594330"))
		block(Rect2(-83,-74,166,8),Color("aa8b5b"))
		if building_kind != "village_house":
			block(Rect2(35,-70,18,36),Color("39654c"))
			draw_circle(Vector2(44,-54),4,Color("d2b56c"))
	PAINTERLY.finish(self,building_kind)
