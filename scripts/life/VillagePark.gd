extends Node2D
## A small non-solid gathering garden using existing art.
## No buildings, tiles, NPCs, property titles or save data are modified.
const PLANT := preload("res://assets/visual/props/plant.png")
const SHRUBS := [Vector2(-125,-78),Vector2(125,-78),Vector2(-125,80),Vector2(125,80)]

func _ready() -> void:
	name = "VillageConversationGarden"
	z_index = 0
	for place in SHRUBS:
		var plant := Sprite2D.new()
		plant.texture = PLANT
		plant.position = place
		plant.scale = Vector2.ONE * minf(38.0/float(PLANT.get_width()),38.0/float(PLANT.get_height()))
		plant.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(plant)


	# Open-air village coffee garden: chairs retain their existing world IDs.
	for at in [Vector2(-90,-10),Vector2(0,-10),Vector2(90,-10)]:
		var table := Sprite2D.new()
		table.texture = load("res://assets/packs/dergah-kit/table.png")
		table.position = at
		table.scale = Vector2.ONE * (60.0/table.texture.get_width())
		table.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(table)
