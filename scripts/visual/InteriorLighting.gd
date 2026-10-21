extends Node2D
## Real indoor lights and furniture occluders, independent from outdoor weather.
const VISUALS = preload("res://scripts/visual/MainVisuals.gd")
var room
var windows: Array[PointLight2D] = []
var fire: PointLight2D
var occluders: Node2D
var signature := ""
func setup(home) -> void:
	room = home
	for x in [466,756]:
		var lamp := PointLight2D.new()
		VISUALS.configure_lamp(lamp,2.6)
		lamp.range_item_cull_mask = 2
		lamp.position = Vector2(x,175)
		lamp.color = Color("fff0cc")
		lamp.energy = 0.22
		lamp.height = 85
		add_child(lamp)
		windows.append(lamp)
	fire = PointLight2D.new()
	VISUALS.configure_lamp(fire,1.8)
	fire.range_item_cull_mask = 2
	fire.color = Color("ffad63")
	fire.height = 35
	add_child(fire)
	occluders = Node2D.new()
	add_child(occluders)
func _process(_delta: float) -> void:
	if room==null or not room.visible: return
	fire.enabled = false
	for item in room.furniture:
		if int(item.get("type",-1))==4 or item.get("behavior","")=="fireplace":
			fire.position = Vector2(item.x,item.y)+Vector2(0,12)
			fire.enabled = room.fire_lit
			break
	fire.energy = 0.5+sin(room.effect_time*13)*0.035+sin(room.effect_time*23)*0.02
	var next: String = str(room.furniture.hash())+str(room.building_kind())
	if next==signature: return
	signature = next
	for child in occluders.get_children():
		occluders.remove_child(child)
		child.queue_free()
	for item in room.furniture:
		if int(item.get("type",-1))==7 or not item.get("solid",true): continue
		var rect: Rect2 = room._item_rect(item)
		var foot := Rect2(Vector2(rect.position.x,rect.end.y-12),Vector2(rect.size.x,12))
		VISUALS.occluder(occluders,foot)
	for wall in preload("res://scripts/life/BuildingInteriors.gd").walls(room.building_kind()): VISUALS.occluder(occluders,wall)

