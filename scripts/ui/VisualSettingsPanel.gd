extends PanelContainer
signal setting_applied(options: Dictionary)
signal closed
const DATA := preload("res://scripts/ui/VisualOptions.gd")
const GOLD := Color("dab77c")
var options: Dictionary
var notice: Label

func _ready() -> void:
	name = "VisualSettingsPanel"
	z_index = 100
	position = Vector2(365,125)
	size = Vector2(550,475)
	mouse_filter = Control.MOUSE_FILTER_STOP
	options = DATA.read_settings()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("11171df7")
	style.border_color = GOLD
	style.set_border_width_all(2)
	style.set_content_margin_all(20)
	add_theme_stylebox_override("panel",style)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation",13)
	add_child(layout)
	var title := Label.new()
	title.text = "GÖRSEL EFEKT AYARLARI"
	title.add_theme_font_size_override("font_size",22)
	title.add_theme_color_override("font_color",GOLD)
	layout.add_child(title)
	var toggle := CheckButton.new()
	toggle.text = "Görsel efektler açık"
	toggle.button_pressed = bool(options.enabled)
	toggle.toggled.connect(func(enabled: bool):
		options.enabled = enabled
		_store()
	)
	layout.add_child(toggle)
	var heading := Label.new()
	heading.text = "Işık / yağmur yoğunluğu"
	layout.add_child(heading)
	var slider := HSlider.new()
	slider.min_value = 0.25
	slider.max_value = 1.5
	slider.step = 0.05
	slider.value = float(options.intensity)
	slider.custom_minimum_size = Vector2(320,35)
	slider.value_changed.connect(func(value: float):
		options.intensity = value
		_store()
	)
	layout.add_child(slider)
	var fog_title := Label.new()
	fog_title.text = "Sis miktarı"
	layout.add_child(fog_title)
	var fog := OptionButton.new()
	for entry in ["off","low","normal"]:
		fog.add_item({"off":"Kapalı","low":"Hafif sis","normal":"Normal sis"}[entry])
	fog.select(["off","low","normal"].find(str(options.fog)))
	fog.item_selected.connect(func(index: int):
		options.fog = ["off","low","normal"][index]
		_store()
	)
	layout.add_child(fog)
	var mood := OptionButton.new()
	for label in ["Doğal renk","Sıcak atmosfer","Korku atmosferi"]:
		mood.add_item(label)
	mood.select(["neutral","warm","fear"].find(str(options.mood)))
	mood.item_selected.connect(func(index: int):
		options.mood = ["neutral","warm","fear"][index]
		_store()
	)
	layout.add_child(mood)
	notice = Label.new()
	notice.text = "HUD etkilenmez. Tercihler oyun kaydından ayrı tutulur."
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(notice)
	var close_button := Button.new()
	close_button.text = "KAPAT"
	close_button.pressed.connect(func(): closed.emit())
	layout.add_child(close_button)

func _store() -> void:
	options = DATA.sanitize(options)
	var code: Error = DATA.save_settings(options)
	notice.text = "Görsel tercihler kaydedildi." if code == OK else "Tercihler yazılamadı: "+str(code)
	setting_applied.emit(options.duplicate(true))
