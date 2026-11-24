extends Control
## Standalone launcher. Core Game.gd remains directly instantiable by regression tests.
const BOOT := preload("res://scripts/ui/BootState.gd")
const SAVE_STORE := preload("res://scripts/life/SaveStore.gd")
const SLOTS := preload("res://scripts/ui/SaveSlots.gd")
const BG := preload("res://assets/visual/title/homecoming.png")
const GOLD := Color("dfba7b")
const CREAM := Color("f3e4cb")
const SAVE := "user://tanrilarin_cagi_godot_v04.json"
const LEGACY := "user://tanrilarin_cagi_godot_v01.json"
var name_input: LineEdit
var notice: Label
var details: VBoxContainer
var load_picker: OptionButton
var available_saves: Array[Dictionary] = []

func _ready() -> void:
	# Keep headless main-scene smoke tests exercising the real Game scene.
	if DisplayServer.get_name() == "headless":
		BOOT.action = "test"
		call_deferred("_enter_game")
		return
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var background := TextureRect.new()
	background.texture = BG
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	var shade := ColorRect.new()
	shade.color = Color(0.018,0.025,0.031,0.48)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var left := PanelContainer.new()
	left.position = Vector2(42,36)
	left.size = Vector2(466,650)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("11181de9")
	style.border_color = Color("bd9255")
	style.set_border_width_all(2)
	style.set_corner_radius_all(7)
	style.set_content_margin_all(20)
	left.add_theme_stylebox_override("panel",style)
	add_child(left)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",14)
	left.add_child(column)
	_text(column,"TANRILARIN ÇAĞI",31,GOLD)
	_text(column,"KARAKUYU · BABA YADİGÂRI",15,CREAM)
	_text(column,"18 yaşındasın. Babanın eski evi artık senin. Köye dön, komşularınla tanış, babandan kalan anahtarla eve gir ve kendi yolunu seç.",16,CREAM)
	_text(column,"KARAKTER ADI",13,GOLD)
	name_input = LineEdit.new()
	name_input.text = "Kurucu"
	name_input.max_length = 24
	name_input.custom_minimum_size.y = 42
	column.add_child(name_input)
	_button(column,"YENİ OYUN · 3D KÖY",_start_new)
	load_picker = OptionButton.new()
	load_picker.custom_minimum_size.y = 38
	load_picker.tooltip_text = "Kayıt yuvasını seç. Yeni Oyun her zaman ayrı bir yuva oluşturur."
	column.add_child(load_picker)
	_refresh_save_choices()
	_button(column,"OYUN YÜKLE · 3D KÖY",_start_load)
	_button(column,"AYARLAR",_toggle_settings)
	_button(column,"ÇIKIŞ",func(): get_tree().quit())
	notice = _text(column,"Mevcut kayıtlar korunur. Yeni oyun eski kaydı otomatik silmez.",13,CREAM)
	details = VBoxContainer.new()
	details.visible = false
	column.add_child(details)
	_text(details,"Görüntü: F11 tam ekran · Ses: sistem ayarları · Malzeme testi aşağıda.",13,CREAM)
	_button(details,"GÖRSEL AYARLARI",_open_visual_options)
	_button(details,"MATERYAL TEST ODASINI AÇ",_open_material_room)

func _text(parent: Node, value: String, font_size: int, tone: Color) -> Label:
	var result := Label.new()
	result.text = value
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.add_theme_font_size_override("font_size",font_size)
	result.add_theme_color_override("font_color",tone)
	result.add_theme_font_override("font",preload("res://assets/fonts/SourceSans3.tres"))
	parent.add_child(result)
	return result

func _button(parent: Node, value: String, callback: Callable) -> void:
	var result := Button.new()
	result.text = value
	result.custom_minimum_size.y = 38
	result.add_theme_font_size_override("font_size",16)
	result.pressed.connect(callback)
	parent.add_child(result)

func _toggle_settings() -> void:
	details.visible = not details.visible

func _open_visual_options() -> void:
	var settings := preload("res://scripts/ui/VisualSettingsPanel.gd").new()
	add_child(settings)
	settings.closed.connect(settings.queue_free)

func _open_material_room() -> void:
	var room: Node2D = preload("res://scenes/MaterialTestRoom.tscn").instantiate()
	add_child(room)
	room.closed.connect(func(): notice.text="Malzeme testi kapandı; kayıtlar değiştirilmedi.")

func _refresh_save_choices() -> void:
	available_saves = SLOTS.list_entries()
	load_picker.clear()
	for entry in available_saves:
		load_picker.add_item(str(entry.label))
	if available_saves.is_empty():
		load_picker.add_item("Henüz kayıt yok")
		load_picker.disabled = true
	else:
		load_picker.disabled = false

func _start_new() -> void:
	var fresh_path := SLOTS.new_path()
	if fresh_path.is_empty():
		notice.text = "Yeni kayıt yuvası ayrılamadı. Kayıtların korunuyor."
		return
	BOOT.player_name = BOOT.clean_name(name_input.text)
	BOOT.save_path = fresh_path
	BOOT.action = "new"
	_enter_game()

func _start_load() -> void:
	if available_saves.is_empty() or load_picker.selected<0:
		notice.text = "Geçerli kayıt bulunamadı. Yeni Oyun ile başlayabilirsin."
		return
	var location: String = str(available_saves[load_picker.selected].path)
	var record: Dictionary = SAVE_STORE.read(location)
	if not SLOTS.safe_path(location) or record.is_empty() or not SAVE_STORE.valid_game(record):
		notice.text = "Kayıt doğrulanamadı. Diğer kayıtların korunuyor."
		_refresh_save_choices()
		return
	BOOT.save_path = location
	BOOT.action = "load"
	_enter_game()

func _enter_game() -> void:
	var scene := "res://scenes/Main.tscn" if DisplayServer.get_name()=="headless" else "res://experiments/street3d/main_village.tscn"
	var error := get_tree().change_scene_to_file(scene)
	if error != OK:
		BOOT.action = ""
		if notice != null: notice.text = "Oyun sahnesi açılamadı: "+str(error)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_F11:
		var mode := DisplayServer.window_get_mode()
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if mode == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
		get_viewport().set_input_as_handled()
