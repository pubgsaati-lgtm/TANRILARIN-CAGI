extends Node2D
class_name CagiWorld
## Visible landscape and non-destructive collision footprints.
const HOUSES = [
	["Ev", 610, 514, 0], ["Demirci", 920, 428, 1],
	["Han", 1605, 494, 2], ["Dokumaci", 1950, 560, 3],
	["Samanlik", 552, 1105, 4], ["Ev", 930, 1210, 1],
	["Tapinak", 1710, 1182, 0], ["Ev", 2050, 1096, 2]
]
var depth_root: Node2D
var player
var town_objects: Array = []
var lights: Array = []
var altar_node: Node2D

func _ready() -> void:
	var grass := Sprite2D.new()
	grass.texture = load("res://assets/terrain/karakuyu_ground.png")
	grass.centered = false
	grass.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(grass)
	var modulator := CanvasModulate.new()
	modulator.name = "WorldColor"
	modulator.color = Color(1, 1, 1)
	add_child(modulator)
	depth_root = Node2D.new()
	depth_root.name = "YSortedActorsAndProps"
	depth_root.y_sort_enabled = true
	add_child(depth_root)
	for h in HOUSES:
		add_object("res://assets/objects/house_%d.png" % int(h[3]), Vector2(float(h[1]), float(h[2])), 0.0)
		add_collision(Vector2(float(h[1]), float(h[2]) - 17), Vector2(102, 34))
	var rng := RandomNumberGenerator.new()
	rng.seed = 516771
	# Woods are placed outside the central square and major footpaths.
	for i in range(122):
		var x := rng.randf_range(85.0, 2430.0)
		var y := rng.randf_range(115.0, 1550.0)
		if pow((x - 1260.0) / 445.0, 2.0) + pow((y - 810.0) / 350.0, 2.0) < 1.0: continue
		var beside_house := false
		for h in HOUSES:
			if Vector2(float(h[1]),float(h[2])).distance_to(Vector2(x,y)) < 105.0:
				beside_house = true
		if beside_house: continue
		add_object("res://assets/objects/tree_%d.png" % rng.randi_range(0,4), Vector2(x,y), -1.0)
	add_object("res://assets/objects/stage.png", Vector2(1250, 780), -1.0)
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
	node.add_child(s)
	depth_root.add_child(node)
	town_objects.append(node)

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

func set_lighting(hour: float, winter: bool) -> void:
	var tone: Color
	if hour >= 20.0 or hour < 5.0:
		tone = Color(0.36,0.43,0.61)
	elif hour < 7.0 or hour > 18.0:
		tone = Color(0.69,0.69,0.77)
	else:
		tone = Color(0.94,0.94,0.90) if winter else Color(1.0,0.96,0.91)
	get_node("WorldColor").color = tone
	for lamp in lights:
		lamp.enabled = hour >= 18.0 or hour < 7.0

func show_altar() -> void:
	if altar_node == null:
		add_object("res://assets/objects/altar.png", Vector2(1250, 1032), -1.0)
		altar_node = town_objects[town_objects.size() - 1]

func hide_altar() -> void:
	if altar_node != null:
		town_objects.erase(altar_node)
		altar_node.queue_free()
		altar_node = null
