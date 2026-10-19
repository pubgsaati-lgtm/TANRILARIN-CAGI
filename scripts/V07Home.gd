extends Control
## V0.7 playable 2D home: draggable furniture, bed, chair, sofa, fireplace, storage.
signal home_action(action_name: String, payload: Dictionary)
var furniture: Array[Dictionary] = []
var selected: int = -1
var dragging: bool = false
var drag_delta: Vector2 = Vector2.ZERO
var status: Label
var furniture_option: OptionButton
const ROOM := Rect2(165,115,950,500)
const NAMES := ["Yatak","Koltuk","Sandalye","Masa","Şömine","Sandık","Kitaplık","Halı"]
const COLORS := [Color("a6a0cf"),Color("916d4f"),Color("966b4b"),Color("906342"),
	Color("914437"),Color("715439"),Color("72543b"),Color("734f5b")]

func _ready() -> void:
	name = "HomeInterior"
	size = Vector2(1280,720)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var bar: HBoxContainer = HBoxContainer.new()
	bar.position = Vector2(155,26)
	bar.size = Vector2(970,43)
	add_child(bar)
	var title: Label = Label.new()
	title.text = "EVİM · MOBİLYALARI FAREYLE TAŞI · SEÇİLİ EŞYAYI KULLAN"
	title.add_theme_font_size_override("font_size",18)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(title)
	var close: Button = Button.new()
	close.text = "EVDEN ÇIK (ESC)"
	close.pressed.connect(func(): home_action.emit("exit",{}))
	bar.add_child(close)
	var tools: HBoxContainer = HBoxContainer.new()
	tools.position = Vector2(160,647)
	tools.size = Vector2(955,42)
	add_child(tools)
	furniture_option = OptionButton.new()
	furniture_option.custom_minimum_size = Vector2(160,36)
	for item in NAMES:
		furniture_option.add_item(item)
	tools.add_child(furniture_option)
	var place: Button = Button.new()
	place.text = "EŞYA EKLE (3 ALTIN)"
	place.pressed.connect(func(): home_action.emit("add_furniture",{"type":furniture_option.selected}))
	tools.add_child(place)
	var use_item: Button = Button.new()
	use_item.text = "SEÇİLİ EŞYAYI KULLAN (E)"
	use_item.pressed.connect(_use_selected)
	tools.add_child(use_item)
	var rotate: Button = Button.new()
	rotate.text = "DÖNDÜR (R)"
	rotate.pressed.connect(_rotate_selected)
	tools.add_child(rotate)
	var remove: Button = Button.new()
	remove.text = "KALDIR"
	remove.pressed.connect(_remove_selected)
	tools.add_child(remove)
	status = Label.new()
	status.position = Vector2(185,70)
	status.size = Vector2(900,34)
	status.add_theme_font_size_override("font_size",15)
	add_child(status)
	queue_redraw()

func _default_items() -> Array[Dictionary]:
	return [
		{"type":0,"x":300.0,"y":235.0,"rotation":0},
		{"type":1,"x":540.0,"y":398.0,"rotation":0},
		{"type":3,"x":670.0,"y":360.0,"rotation":0},
		{"type":4,"x":920.0,"y":235.0,"rotation":0},
		{"type":5,"x":995.0,"y":490.0,"rotation":0},
		{"type":6,"x":820.0,"y":239.0,"rotation":0},
		{"type":7,"x":625.0,"y":460.0,"rotation":0}
	]

func configure(items: Array, start_furnished: bool = true) -> void:
	furniture.clear()
	if items.is_empty() and start_furnished:
		furniture = _default_items()
	else:
		for raw_item in items:
			if raw_item is Dictionary:
				var item: Dictionary = raw_item.duplicate(true)
				item["type"] = clampi(int(item.get("type",0)),0,NAMES.size()-1)
				item["x"] = clampf(float(item.get("x",400)),ROOM.position.x+28,ROOM.end.x-28)
				item["y"] = clampf(float(item.get("y",300)),ROOM.position.y+28,ROOM.end.y-28)
				furniture.append(item)
	selected = -1
	_set_status("Evine hoş geldin. Eşyayı seçip sürükle; E ile kullan.")
	queue_redraw()

func snapshot() -> Array:
	return furniture.duplicate(true)

func add_piece(kind: int) -> void:
	var type_id: int = clampi(kind,0,NAMES.size()-1)
	furniture.append({"type":type_id,"x":600.0,"y":300.0,"rotation":0})
	selected = furniture.size()-1
	_set_status(NAMES[type_id]+" eklendi. Yeni yerine sürükle.")
	home_action.emit("layout",{"items":snapshot()})
	queue_redraw()

func _item_size(kind: int) -> Vector2:
	match kind:
		0: return Vector2(116,76)
		1: return Vector2(105,64)
		2: return Vector2(40,38)
		3: return Vector2(88,64)
		4: return Vector2(95,62)
		5: return Vector2(70,50)
		6: return Vector2(100,38)
		7: return Vector2(170,105)
	return Vector2(65,45)

func _item_rect(item: Dictionary) -> Rect2:
	var dim: Vector2 = _item_size(int(item["type"]))
	if int(item.get("rotation",0)) % 2 != 0:
		dim = Vector2(dim.y,dim.x)
	return Rect2(Vector2(float(item["x"]),float(item["y"]))-dim*0.5,dim)

func _draw() -> void:
	draw_rect(Rect2(0,0,1280,720),Color("0c1011"))
	draw_rect(ROOM.grow(13),Color("5d4c38"))
	draw_rect(ROOM,Color("957451"))
	for x in range(0,int(ROOM.size.x/32.0)+1):
		var xx: float = ROOM.position.x+float(x)*32.0
		draw_line(Vector2(xx,ROOM.position.y),Vector2(xx,ROOM.end.y),Color(0.31,0.20,0.12,0.30),2.0)
	for y in range(0,int(ROOM.size.y/28.0)+1):
		var yy: float = ROOM.position.y+float(y)*28.0
		draw_line(Vector2(ROOM.position.x,yy),Vector2(ROOM.end.x,yy),Color(0.26,0.18,0.10,0.16),1.0)
	# Walls, door and window are visible in the same room.
	draw_rect(Rect2(155,100,970,25),Color("554235"))
	draw_rect(Rect2(155,112,20,516),Color("4e372d"))
	draw_rect(Rect2(1105,112,20,516),Color("4e372d"))
	draw_rect(Rect2(155,609,405,18),Color("4e372d"))
	draw_rect(Rect2(720,609,405,18),Color("4e372d"))
	draw_rect(Rect2(560,612,160,13),Color("c7a06e"))
	draw_rect(Rect2(542,108,122,14),Color("6596a5"))
	var font: Font = ThemeDB.fallback_font
	for i in range(furniture.size()):
		var item: Dictionary = furniture[i]
		var kind: int = int(item.get("type",0))
		var rect: Rect2 = _item_rect(item)
		var base_color: Color = COLORS[kind]
		if kind == 7:
			draw_rect(rect,base_color.darkened(0.30))
			draw_rect(rect.grow(-8),base_color)
		else:
			draw_rect(rect.grow(4),Color("3d2c22"))
			draw_rect(rect,base_color)
			if kind == 4:
				draw_rect(rect.grow(-9),Color("25211d"))
				draw_circle(rect.get_center(),15,Color("f2a03b"))
				draw_circle(rect.get_center()+Vector2(7,-6),6,Color("fbe39c"))
			if kind == 0:
				draw_rect(Rect2(rect.position+Vector2(8,7),Vector2(rect.size.x-16,17)),Color("ded4b4"))
		if i == selected:
			draw_rect(rect.grow(6),Color("ffdd82"),false,3.0)
		var label_pos: Vector2 = rect.get_center()+Vector2(-rect.size.x*0.34,5)
		draw_string(font,label_pos,NAMES[kind],HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("f5e7cc"))
	draw_circle(Vector2(640,576),16,Color("ccb28c"))
	draw_string(font,Vector2(595,605),"KURUCU",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("f3f0d9"))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var click: InputEventMouseButton = event as InputEventMouseButton
		if click.button_index != MOUSE_BUTTON_LEFT:
			return
		if click.pressed:
			selected = -1
			for idx in range(furniture.size()-1,-1,-1):
				var item: Dictionary = furniture[idx]
				if _item_rect(item).has_point(click.position):
					selected = idx
					drag_delta = Vector2(float(item["x"]),float(item["y"]))-click.position
					dragging = true
					_set_status(NAMES[int(item["type"])]+" seçildi. Taşı veya E ile kullan.")
					break
		else:
			if dragging:
				home_action.emit("layout",{"items":snapshot()})
			dragging = false
		queue_redraw()
		accept_event()
	elif event is InputEventMouseMotion and dragging and selected >= 0:
		var move_event: InputEventMouseMotion = event as InputEventMouseMotion
		furniture[selected]["x"] = clampf(move_event.position.x+drag_delta.x,ROOM.position.x+65,ROOM.end.x-65)
		furniture[selected]["y"] = clampf(move_event.position.y+drag_delta.y,ROOM.position.y+55,ROOM.end.y-55)
		queue_redraw()
		accept_event()

func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey):
		return
	var key: InputEventKey = event as InputEventKey
	if not key.pressed or key.echo:
		return
	if key.keycode == KEY_ESCAPE:
		home_action.emit("exit",{})
	elif key.keycode == KEY_E:
		_use_selected()
	elif key.keycode == KEY_R:
		_rotate_selected()
	else:
		return
	get_viewport().set_input_as_handled()

func _set_status(message: String) -> void:
	if status != null:
		status.text = message

func _use_selected() -> void:
	if selected < 0 or selected >= furniture.size():
		_set_status("Önce bir mobilyaya tıkla.")
		return
	var kind: int = int(furniture[selected]["type"])
	match kind:
		0: home_action.emit("sleep",{})
		1,2: home_action.emit("sit",{})
		4: home_action.emit("fire",{})
		5: home_action.emit("chest",{})
		6: home_action.emit("bookshelf",{})
		_: home_action.emit("rest",{})

func _rotate_selected() -> void:
	if selected < 0 or selected >= furniture.size():
		return
	furniture[selected]["rotation"] = posmod(int(furniture[selected].get("rotation",0))+1,4)
	home_action.emit("layout",{"items":snapshot()})
	queue_redraw()

func _remove_selected() -> void:
	if selected < 0 or selected >= furniture.size():
		return
	furniture.remove_at(selected)
	selected = -1
	home_action.emit("layout",{"items":snapshot()})
	queue_redraw()
