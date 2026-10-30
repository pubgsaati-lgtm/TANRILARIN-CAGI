extends PanelContainer
var life
var transcript: RichTextLabel
var entry: LineEdit
var notice: Label
var replies: VBoxContainer
var topics: OptionButton
var mode: OptionButton
var volume: HSlider
var topic_keys: Array = []
func _ready() -> void:
	position = Vector2(710,95)
	size = Vector2(540,570)
	z_index = 80
	var skin = preload("res://scripts/V08Skin.gd")
	var style = skin.panel()
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	add_theme_stylebox_override("panel",style)
	var theme_data := Theme.new()
	theme_data.default_font = preload("res://assets/fonts/SourceSans3.tres")
	theme_data.default_font_size = 17
	theme = theme_data
	var box := VBoxContainer.new()
	add_child(box)
	var heading := HBoxContainer.new()
	box.add_child(heading)
	var title := Label.new()
	title.text = "CANLI SOHBET"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	button(heading,"Bitir",func(): life.conversation.end(); hide())
	button(heading,"Gizle · Esc",hide)
	topics = OptionButton.new()
	box.add_child(topics)
	topics.item_selected.connect(func(index):
		var key: String = topic_keys[index]
		var outcome: Dictionary = life.conversation.set_topic("own",key.trim_prefix("book:")) if key.begins_with("book:") else life.conversation.set_topic(key)
		notice.text = outcome.reason)
	button(box,"Konu metnini yazı alanına al",func(): entry.text = life.conversation.excerpt())
	transcript = RichTextLabel.new()
	transcript.custom_minimum_size = Vector2(500,150)
	transcript.size_flags_vertical = Control.SIZE_EXPAND_FILL
	transcript.scroll_following = true
	box.add_child(transcript)
	replies = VBoxContainer.new()
	box.add_child(replies)
	var audio := HBoxContainer.new()
	box.add_child(audio)
	mode = OptionButton.new()
	for label in ["Normal ses","Megafon","Mikrofon / hoparlör"]: mode.add_item(label)
	audio.add_child(mode)
	volume = HSlider.new()
	volume.min_value = 0
	volume.max_value = 100
	volume.value = 50
	volume.custom_minimum_size.x = 110
	audio.add_child(volume)
	button(audio,"Sesi durdur",func(): life.voice.stop())
	var equipment := VBoxContainer.new()
	button(box,"Ses cihazları / Yerleştirme",func(): equipment.visible = not equipment.visible)
	box.add_child(equipment)
	equipment.hide()
	var devices := HBoxContainer.new()
	equipment.add_child(devices)
	for kind in ["megaphone","microphone","speaker"]:
		var key: String = kind
		var label: String = {"megaphone":"Megafon · 15","microphone":"Mikrofon · 20","speaker":"Hoparlör · 30"}[key]
		button(devices,label,func(): notice.text = life.community.install(key).reason)
	button(equipment,"Mikrofonu yanıma yerleştir",func(): notice.text = life.broadcast_equipment.move_microphone().reason)
	entry = LineEdit.new()
	entry.max_length = 450
	entry.placeholder_text = "Konuşmanı yaz · Enter ile söyle"
	box.add_child(entry)
	entry.text_submitted.connect(func(_text): send())
	button(box,"Söyle",send)
	notice = Label.new()
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(notice)
	life.conversation.changed.connect(refresh)
	hide()
func button(parent: Node, caption: String, callback: Callable) -> void:
	var control := Button.new()
	preload("res://scripts/V08Skin.gd").button(control)
	control.text = caption
	control.tooltip_text = caption
	control.clip_text = true
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	control.pressed.connect(callback)
	parent.add_child(control)
func open_chat() -> void:
	var outcome: Dictionary = life.conversation.start()
	if not outcome.ok: life.game._toast(outcome.reason); return
	life.close()
	topics.clear()
	topic_keys.clear()
	for key in life.conversation.topics:
		topic_keys.append(key)
		topics.add_item(life.conversation.topics[key].name)
	for key in life.conversation.book_options():
		topic_keys.append("book:"+key)
		topics.add_item("Öğretim · "+str(life.conversation.book_options()[key]))
	var selected: String = "book:"+str(life.conversation.data().book) if life.conversation.data().topic=="own" else str(life.conversation.data().topic)
	topics.select(maxi(0,topic_keys.find(selected)))
	show()
	refresh()
	entry.grab_focus()
func send() -> void:
	var outcome: Dictionary = life.conversation.send(entry.text,["normal","megaphone","speaker"][mode.selected],int(volume.value))
	notice.text = outcome.reason
	if outcome.ok: entry.clear()
	entry.grab_focus()
func refresh() -> void:
	if transcript==null: return
	transcript.text = ""
	for line in life.conversation.data().log: transcript.text += str(line.who)+": "+str(line.text)+"\n\n"
	for child in replies.get_children(): replies.remove_child(child); child.queue_free()
	var pending: Dictionary = life.conversation.data().pending
	if pending.is_empty(): return
	for index in range(pending.topic.answers.size()):
		var answer_index: int = index
		button(replies,str(pending.topic.answers[index].text).substr(0,85),func(): notice.text = life.conversation.answer(answer_index).reason; refresh())
func _input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		hide()
		get_viewport().set_input_as_handled()
func _process(_delta: float) -> void:
	if visible and (not life.game.inside_home or not life.conversation.data().active): hide()
