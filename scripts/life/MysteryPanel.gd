extends CanvasLayer
const CAVE = preload("res://assets/visual/exploration/cave_interior.png")
const FLOOR = preload("res://assets/visual/materials/stone.png")
const WALL = preload("res://assets/visual/materials/wall.png")
const ALTAR = preload("res://assets/packs/room-kit/altar.png")
const BOOKS = preload("res://assets/packs/dergah-kit/bookshelf.png")
const DOOR = preload("res://assets/packs/dergah-kit/door.png")
const CANDLE = preload("res://assets/packs/room-kit/candle.png")
var life
var screen: Control
var board: Control
var message: Label
var actions: HBoxContainer
var was_paused := false
var opened := false

func setup(system) -> void:
	life = system
	life.mystery.panel = self
	layer = 160
	process_mode = Node.PROCESS_MODE_ALWAYS
	screen = Control.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(screen)
	var shade := ColorRect.new()
	shade.color = Color(0.025,0.035,0.06,0.98)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(shade)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 24
	column.offset_right = -24
	column.offset_top = 16
	column.offset_bottom = -16
	screen.add_child(column)
	var title := Label.new()
	title.text = "GİZLİ GEÇİT / RÜYA  ·  Ok tuşları veya WASD ile yürü  ·  F5 kaydet"
	column.add_child(title)
	board = Control.new()
	board.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	board.custom_minimum_size = Vector2(0,220)
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board.draw.connect(_draw_room)
	column.add_child(board)
	message = Label.new()
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.custom_minimum_size.y = 70
	column.add_child(message)
	actions = HBoxContainer.new()
	column.add_child(actions)
	screen.hide()

func open_chapter() -> void:
	if life.game.game_over: return
	if not opened:
		was_paused = get_tree().paused
		get_tree().paused = true
		opened = true
	screen.show()
	_refresh()

func _refresh() -> void:
	for child in actions.get_children():
		actions.remove_child(child)
		child.queue_free()
	var mode: String = life.mystery.data().mode
	if mode=="dream":
		message.text = "Rüyadasın. Kuzeydeki ışığa yürü, dinle veya gölgeyi izle. İstediğinde uyanabilirsin."
		_button("Işığı dinle",func(): _act("listen"))
		_button("Gölgeyi izle",func(): _act("follow"))
	elif mode=="tomb":
		message.text = "Eski tapınak · Kuzey: kitabe; doğu: ayin taşı; güney: dönüş. Korku: %d" % int(life.mystery.data().fear)
		_button("Kitabeyi oku",func(): _act("tablet"))
		_button("Kitapla hazırla",func(): _act("prepare"))
		_button("Ayin / dinle",func(): _act("ritual"))
		_button("Düzeneği araştır",func(): _act("expose"))
	else:
		message.text = "Evinde en az bir saat uyuyunca rüyaya girebilirsin. Gizli tapınak: Çamlık haritası → Fısıltı Mağarası → çözülmüş kuzey mührü. Kitap ve mum götür."
		_button("Gizli geçide gir",func():
			var response: Dictionary = life.mystery.enter_tomb()
			if response.ok: _refresh()
			message.text = response.reason)
	_button("Uyan" if mode=="dream" else "Geri dön",_leave)
	_button("Kaydet",func(): life.game._save_game(); message.text = "Konum ve seçimler kaydedildi.")
	board.queue_redraw()

func _button(text: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.pressed.connect(callback)
	actions.add_child(button)

func _act(action: String) -> void:
	message.text = life.mystery.act(action).reason
	board.queue_redraw()

func _leave() -> void:
	var response: Dictionary = life.mystery.leave()
	message.text = response.reason
	if not response.ok: return
	screen.hide()
	opened = false
	get_tree().paused = was_paused

func _process(delta: float) -> void:
	if life==null: return
	if not opened and life.mystery.data().mode!="": open_chapter()
	if not opened: return
	if life.game.game_over:
		life.mystery.data().mode = ""
		_leave()
		return
	var direction := Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	life.mystery.step(direction,delta)
	board.queue_redraw()

func _input(event: InputEvent) -> void:
	if not opened or not event is InputEventKey or not event.pressed: return
	if event.keycode==KEY_F5: life.game._save_game(); message.text = "Kaydedildi."
	if event.keycode==KEY_ESCAPE: _leave()
	get_viewport().set_input_as_handled()

func _draw_room() -> void:
	var scale: Vector2 = board.size/Vector2(800,500)
	board.draw_set_transform(Vector2.ZERO,0,scale)
	var dream: bool = life.mystery.data().mode=="dream"
	if dream:
		board.draw_texture_rect(CAVE,Rect2(30,50,740,430),false,Color(0.55,0.6,0.95))
	else:
		board.draw_texture_rect(FLOOR,Rect2(30,50,740,430),true,Color(0.65,0.6,0.48))
		board.draw_texture_rect(WALL,Rect2(30,50,740,40),true,Color(0.65,0.6,0.48))
		board.draw_texture_rect(WALL,Rect2(30,50,20,430),true,Color(0.65,0.6,0.48))
		board.draw_texture_rect(WALL,Rect2(750,50,20,430),true,Color(0.65,0.6,0.48))
	for column in [Rect2(160,210,90,90),Rect2(550,210,90,90)]:
		board.draw_texture_rect(WALL,column,true,Color("767080") if dream else Color("777260"))
	var font := ThemeDB.fallback_font
	board.draw_circle(Vector2(400,100),36,Color("b4b8ea"))
	if not dream: board.draw_texture_rect(BOOKS,Rect2(345,65,110,95),false)
	board.draw_string(font,Vector2(345,62),"IŞIK" if dream else "ESKİ KİTABE",HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color.WHITE)
	if not dream:
		board.draw_texture_rect(ALTAR,Rect2(650,125,100,90),false)
		board.draw_texture_rect(CANDLE,Rect2(637,120,24,40),false)
		board.draw_texture_rect(CANDLE,Rect2(737,120,24,40),false)
		board.draw_string(font,Vector2(638,105),"AYİN TAŞI",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color.WHITE)
	board.draw_texture_rect(DOOR,Rect2(365,395,70,80),false,Color(0.7,0.85,0.8))
	board.draw_string(font,Vector2(363,490),"DÖNÜŞ",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color.WHITE)
	if life.mystery.data().mode!="":
		var at := Vector2(life.mystery.data().x,life.mystery.data().y)
		board.draw_circle(at,13,Color("e6cf98"))
		board.draw_circle(at+Vector2(0,-15),8,Color("ffe4ba"))
	board.draw_set_transform(Vector2.ZERO)
