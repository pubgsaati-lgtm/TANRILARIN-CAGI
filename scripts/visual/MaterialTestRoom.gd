extends Node2D
## Interactive 2D material test room; the same surface implementation runs in homes.
signal closed
const IMPORTED = preload("res://scripts/visual/ImportedMaterials.gd")
const VISUALS = preload("res://scripts/visual/MainVisuals.gd")
var lamp: PointLight2D
var moving := true
var wet := false
var elapsed := 0.0
var material_id := "WoodFloor064"
var status: Label
var chooser: OptionButton
var wall_enabled := true
const ROOM_ID := "demo.material_room"
const FLOOR := Rect2(180,280,920,320)
const WALL := Rect2(180,175,920,105)
const WINDOW := Rect2(760,190,125,75)
const DOOR := Rect2(610,175,70,105)

func _ready() -> void:
	z_index = 250
	IMPORTED.reload()
	lamp = PointLight2D.new()
	VISUALS.configure_lamp(lamp,3.4)
	lamp.range_item_cull_mask = 3
	lamp.energy = 1.5
	lamp.height = 70
	lamp.position = Vector2(640,330)
	add_child(lamp)
	var ambient := CanvasModulate.new()
	ambient.color = Color("636773")
	add_child(ambient)
	VISUALS.occluder(self,Rect2(440,370,210,75))
	VISUALS.occluder(self,Rect2(920,300,90,110))
	var layer := CanvasLayer.new()
	layer.layer = 60
	add_child(layer)
	var controls := HBoxContainer.new()
	controls.position = Vector2(30,28)
	controls.add_theme_constant_override("separation",10)
	controls.add_theme_font_override("font",preload("res://assets/fonts/SourceSans3.tres"))
	layer.add_child(controls)
	chooser = OptionButton.new()
	chooser.add_item("Malzeme seç")
	for identifier in IMPORTED.document.get("library",{}): chooser.add_item(identifier)
	chooser.select(1 if chooser.item_count>1 else 0)
	chooser.item_selected.connect(func(index: int):
		if index>0:
			material_id = chooser.get_item_text(index)
			update_material()
	)
	controls.add_child(chooser)
	for label in ["Işık hareketi · Space","Kuru / Islak · W","Duvarı boya","Döndür 90°","Kapat · Esc"]:
		var button := Button.new()
		button.text = label
		button.add_theme_font_override("font",preload("res://assets/fonts/SourceSans3.tres"))
		controls.add_child(button)
		button.pressed.connect(func():
			match label:
				"Işık hareketi · Space": moving = not moving
				"Kuru / Islak · W": wet = not wet
				"Duvarı boya": wall_enabled = not wall_enabled
				"Döndür 90°":
					var settings: Dictionary = IMPORTED.document.rooms[ROOM_ID].floor
					settings.angle = 90 if settings.angle==0 else 0
				"Kapat · Esc": close()
			update_material()
		)
	status = Label.new()
	status.position = Vector2(35,665)
	status.add_theme_font_override("font",preload("res://assets/fonts/SourceSans3.tres"))
	status.add_theme_font_size_override("font_size",20)
	layer.add_child(status)
	update_material()

func update_material() -> void:
	if not IMPORTED.document.get("library",{}).has(material_id): return
	var settings: Dictionary = IMPORTED.document.get("rooms",{}).get(ROOM_ID,{}).get("floor",{"tile":160,"angle":0,"wetness":0,"parallax":0})
	settings.material = material_id
	settings.wetness = 1.0 if wet else 0.0
	IMPORTED.document.rooms[ROOM_ID] = {"floor":settings}
	if wall_enabled:
		var wall: Dictionary = settings.duplicate(true)
		wall.wetness = 0.0
		IMPORTED.document.rooms[ROOM_ID].wall = wall
	if status!=null:
		var has_ao: bool = IMPORTED.document.library[material_id].maps.has("ao")
		status.text = "%s · %s · AO: %s · Normal + Roughness · 2B ışık / gerçek gölge" % [material_id,"Yerel ıslaklık" if wet else "Kuru","var" if has_ao else "yok, nötr beyaz"]
	queue_redraw()

func _process(delta: float) -> void:
	elapsed += delta
	if moving: lamp.position = Vector2(640+sin(elapsed*0.65)*330,330+cos(elapsed*0.5)*100)
	elif Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): lamp.position = get_global_mouse_position()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo: return
	if event.keycode==KEY_ESCAPE: close()
	elif event.keycode==KEY_SPACE: moving = not moving
	elif event.keycode==KEY_W:
		wet = not wet
		update_material()
	else: return
	get_viewport().set_input_as_handled()

func close() -> void:
	closed.emit()
	queue_free()

func _draw() -> void:
	IMPORTED.clear_surfaces(self)
	# Background pieces deliberately exclude material areas, so behind-parent surfaces remain visible.
	for area in [Rect2(0,0,1280,175),Rect2(0,175,180,545),Rect2(1100,175,180,545),Rect2(180,600,920,120)]: draw_rect(area,Color("141c24"))
	if not IMPORTED.surface(self,ROOM_ID,"floor",FLOOR): draw_rect(FLOOR,Color("73583f"))
	var holes: Array[Rect2] = [WINDOW,DOOR]
	if not IMPORTED.surface(self,ROOM_ID,"wall",WALL,holes):
		var pieces: Array[Rect2] = [WALL]
		for hole in holes:
			var next: Array[Rect2] = []
			for piece in pieces: next.append_array(preload("res://scripts/visual/MaterialSurface.gd").subtract(piece,hole))
			pieces = next
		for piece in pieces: draw_rect(piece,Color("a0957d"))
	draw_rect(WINDOW,Color("7ea0b3"))
	draw_rect(WINDOW.grow(4),Color("574533"),false,8)
	draw_line(WINDOW.get_center()-Vector2(0,37),WINDOW.get_center()+Vector2(0,37),Color("3c332d"),5)
	draw_rect(DOOR,Color("2b2422"))
	draw_rect(DOOR.grow(4),Color("7b6046"),false,7)
	draw_rect(Rect2(440,370,210,75),Color("483527"))
	draw_rect(Rect2(445,365,200,65),Color("a07c4d"))
	draw_rect(Rect2(920,300,90,110),Color("4b3730"))
	for row in range(3): draw_line(Vector2(925,320+row*30),Vector2(1005,320+row*30),Color("b39a67"),5)
	draw_rect(FLOOR,Color("c6aa75"),false,3)


