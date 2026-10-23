extends CanvasLayer
var survival
var window: PanelContainer
var shade: ColorRect
var body: VBoxContainer
var previous_pause := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	shade = ColorRect.new()
	shade.color = Color(0.02,0.04,0.03,0.8)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	window = PanelContainer.new()
	window.add_theme_stylebox_override("panel",preload("res://scripts/V08Skin.gd").panel())
	var font_theme := Theme.new()
	font_theme.default_font = preload("res://assets/fonts/SourceSans3.tres")
	font_theme.default_font_size = 20
	window.theme = font_theme
	shade.add_child(window)
	var outer := VBoxContainer.new()
	window.add_child(outer)
	var close_button := Button.new()
	close_button.text = "Mevsim / Hane hazırlığı · Kapat (Esc)"
	close_button.pressed.connect(close)
	outer.add_child(close_button)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(scroll)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	shade.hide()
	window.hide()

func _unhandled_key_input(event: InputEvent) -> void:
	if not window.visible: return
	if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()

func open() -> void:
	if not window.visible: previous_pause = get_tree().paused
	for child in body.get_children(): body.remove_child(child); child.queue_free()
	for line in survival.status_lines():
		var label := Label.new()
		label.text = line
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(label)
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	window.position = Vector2(24,60)
	window.size = Vector2(maxf(260,viewport_size.x-48),maxf(200,viewport_size.y-100))
	shade.show()
	window.show()
	get_tree().paused = true

func close() -> void:
	if not window.visible: return
	window.hide()
	shade.hide()
	get_tree().paused = previous_pause
