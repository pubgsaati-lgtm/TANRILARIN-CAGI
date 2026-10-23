extends Node2D
## A small non-solid gathering garden using existing art.
## No buildings, tiles, NPCs, property titles or save data are modified.
const PLANT := preload("res://assets/visual/props/plant.png")
const SHRUBS := [Vector2(-125,-78),Vector2(125,-78),Vector2(-125,80),Vector2(125,80)]

func _ready() -> void:
	name = "VillageConversationGarden"
	z_index = -1
	for place in SHRUBS:
		var plant := Sprite2D.new()
		plant.texture = PLANT
		plant.position = place
		plant.scale = Vector2.ONE * minf(38.0/float(PLANT.get_width()),38.0/float(PLANT.get_height()))
		plant.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(plant)

func _draw() -> void:
	var ground := Rect2(-142,-104,284,208)
	# Subtle ground dressing; still uses the existing grass scene beneath.
	draw_rect(ground,Color(0.12,0.23,0.12,0.17),true)
	draw_rect(ground,Color("80734f",0.55),false,2.0)
	for i in range(8):
		var at := Vector2(-94+float(i)*26,0)
		draw_circle(at,11,Color("736c5b",0.54))
		draw_circle(at,7,Color("b5a888",0.35))
	draw_string(ThemeDB.fallback_font,Vector2(-86,-118),"KÖY BAHÇESİ · SOHBET",HORIZONTAL_ALIGNMENT_CENTER,172,13,Color("ecdbb3"))
