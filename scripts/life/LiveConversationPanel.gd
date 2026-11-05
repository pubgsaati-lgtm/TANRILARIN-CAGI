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
var tabs: TabContainer
var status: Label
var page: SpinBox
var summary_text: RichTextLabel
var lodge_panel
var devices: VBoxContainer
var reply_signature := ""
var dragging := false
var resizing := false
var drag_origin := Vector2.ZERO
var original_position := Vector2.ZERO
var original_size := Vector2.ZERO
func _ready() -> void:
	position = Vector2(710,95)
	size = Vector2(540,570)
	custom_minimum_size = Vector2(430,470)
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
	title.text = "CANLI SOHBET · sürükle"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.mouse_filter = Control.MOUSE_FILTER_STOP
	title.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
			dragging = event.pressed
			drag_origin = get_global_mouse_position()
			original_position = position)
	heading.add_child(title)
	button(heading,"Bitir",finish_session)
	button(heading,"Gizle",hide)
	status = label(box,"")
	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(tabs)
	var chat := VBoxContainer.new()
	chat.name = "Sohbet"
	tabs.add_child(chat)
	topics = OptionButton.new()
	chat.add_child(topics)
	topics.item_selected.connect(func(index):
		var key: String = topic_keys[index]
		var outcome: Dictionary = life.conversation.set_topic("own",key.trim_prefix("book:")) if key.begins_with("book:") else life.conversation.set_topic(key)
		notice.text = outcome.reason; refresh())
	transcript = RichTextLabel.new()
	transcript.custom_minimum_size.y = 110
	transcript.size_flags_vertical = Control.SIZE_EXPAND_FILL
	transcript.scroll_following = true
	chat.add_child(transcript)
	var reply_scroll := ScrollContainer.new()
	reply_scroll.custom_minimum_size.y = 145
	reply_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	chat.add_child(reply_scroll)
	replies = VBoxContainer.new()
	replies.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reply_scroll.add_child(replies)
	entry = LineEdit.new()
	entry.max_length = 450
	entry.placeholder_text = "Konuşmanı yaz · Enter ile söyle"
	chat.add_child(entry)
	entry.text_submitted.connect(func(_text): send())
	button(chat,"Söyle",send)
	var setup_scroll := ScrollContainer.new()
	setup_scroll.name = "Kitap ve ses"
	setup_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(setup_scroll)
	var setup_box := VBoxContainer.new()
	setup_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	setup_scroll.add_child(setup_box)
	label(setup_box,"Kitabını Sohbet bölümündeki konu listesinden seç.")
	page = SpinBox.new()
	page.min_value = 1
	page.max_value = 1
	page.prefix = "Sayfa "
	setup_box.add_child(page)
	page.value_changed.connect(func(value):
		if life.conversation.data().topic=="own": notice.text=life.conversation.select_page(int(value)-1).reason; refresh())
	button(setup_box,"Seçili metni yazı alanına al",func(): entry.text=life.conversation.excerpt(); tabs.current_tab=0; entry.grab_focus())
	label(setup_box,"Normal ses yakındakilere ulaşır. Cihazlar için kurulum ve açık güç gerekir.")
	mode = OptionButton.new()
	for caption in ["Normal ses","Megafon","Mikrofon / hoparlör"]: mode.add_item(caption)
	chat.add_child(mode)
	chat.move_child(mode,1)
	volume = HSlider.new()
	volume.min_value = 0
	volume.max_value = 100
	volume.value = 50
	setup_box.add_child(volume)
	label(setup_box,"Ses düzeyi · 0–100")
	button(setup_box,"Seçili sesi dene",func():
		var selected_mode: String = ["normal","megaphone","speaker"][mode.selected]
		if not life.broadcast_equipment.audible(selected_mode): notice.text="Önce seçili cihazı kur ve aç."; return
		life.voice.stop()
		life.voice.configure(selected_mode,int(volume.value))
		life.voice.speak("Merhaba komşularım. Sesimi böyle duyuyorsunuz.")
		notice.text="Ses önizlemesi; toplantı veya inanç puanı değiştirmez.")
	button(setup_box,"Sesi durdur",func(): life.voice.stop())
	if "--dance-demo" in OS.get_cmdline_user_args():
		button(setup_box,"Şarkıyı çal · 10 Ocak 12",func():
			var demo=life.game.get_node_or_null("LodgeDanceDemo")
			if demo!=null: notice.text=demo.play_music(["normal","megaphone","speaker"][mode.selected],int(volume.value)))
		button(setup_box,"Şarkıyı durdur",func():
			var demo=life.game.get_node_or_null("LodgeDanceDemo")
			if demo!=null: demo.stop_music())
	var range_toggle := CheckBox.new()
	range_toggle.text = "Oda içindeki duyulma alanını göster"
	range_toggle.toggled.connect(func(on): life.broadcast_equipment.show_range=on; game_redraw())
	setup_box.add_child(range_toggle)
	mode.item_selected.connect(func(_index): save_voice_selection(); update_range())
	volume.value_changed.connect(func(_value): save_voice_selection(); update_range())
	devices = VBoxContainer.new()
	setup_box.add_child(devices)
	var result_box := VBoxContainer.new()
	result_box.name = "Sonuçlar"
	tabs.add_child(result_box)
	summary_text = RichTextLabel.new()
	summary_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	result_box.add_child(summary_text)
	lodge_panel=preload("res://scripts/life/LodgePanel.gd").new()
	lodge_panel.life=life
	tabs.add_child(lodge_panel)
	notice = label(box,"")
	var resize_handle := Button.new()
	resize_handle.text = "↘ Boyutlandır"
	resize_handle.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
			resizing=event.pressed; drag_origin=get_global_mouse_position(); original_size=size)
	box.add_child(resize_handle)
	life.conversation.changed.connect(refresh)
	hide()
func label(parent: Node, caption: String) -> Label:
	var item := Label.new()
	item.text = caption
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(item)
	return item
func button(parent: Node, caption: String, callback: Callable) -> void:
	var control := Button.new()
	preload("res://scripts/V08Skin.gd").button(control)
	control.text = caption
	control.tooltip_text = caption
	control.clip_text = true
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	control.pressed.connect(callback)
	parent.add_child(control)
func clear_box(box: Node) -> void:
	for child in box.get_children(): box.remove_child(child); child.queue_free()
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
	var settings: Dictionary = life.community.data().settings
	mode.select(maxi(0,["normal","megaphone","speaker"].find(str(settings.mode))))
	volume.set_value_no_signal(int(settings.volume))
	update_range()
	show()
	tabs.current_tab = 0
	refresh()
	entry.grab_focus()
func save_voice_selection() -> void:
	var selected_mode: String = ["normal","megaphone","speaker"][mode.selected]
	life.community.data().settings = {"mode":selected_mode,"volume":int(volume.value)}
	if notice!=null: notice.text="Ses çıkışı: "+mode.get_item_text(mode.selected)

func send() -> void:
	var outcome: Dictionary = life.conversation.send(entry.text,["normal","megaphone","speaker"][mode.selected],int(volume.value))
	notice.text = outcome.reason
	if outcome.ok: entry.clear()
	entry.grab_focus()
func finish_session() -> void:
	if life.lodge.private_id<0 and life.lodge.private_offers.is_empty():
		life.lodge.offer_private()
		if not life.lodge.private_offers.is_empty():
			life.lodge.dismiss_others()
			tabs.current_tab=3
			notice.text="Özel görüşme isteyenler var. Birini seç veya Bitir ile herkesi uğurla."
			refresh()
			return
	life.conversation.end()
	tabs.current_tab=2
	refresh()
func refresh() -> void:
	if lodge_panel!=null: lodge_panel.refresh()
	if transcript==null or notice==null: return
	var chat = life.conversation
	var log_text := ""
	for line in chat.data().log: log_text += str(line.who)+": "+str(line.text)+"\n\n"
	if transcript.text!=log_text: transcript.text=log_text
	var broadcast: Dictionary = life.community.data().broadcast
	var meeting: Dictionary = life.state.data.meetings.get(broadcast.get("meeting",""),{})
	status.text = "Dinleyen %d · Söz isteyen %d · Haber ulaşan %d" % [chat.audience().size(),chat.waiting().size(),meeting.get("notified_ids",[]).size()] if chat.data().active else "Sohbet sona erdi · sonuçlar kaydedildi"
	var pending: Dictionary = chat.data().pending
	var signature := JSON.stringify([pending,chat.waiting(),life.conversation_care.promises(),chat.data().resolved,life.game.coins,life.conversation_care.data().get("people",{})])
	if signature!=reply_signature:
		reply_signature=signature
		clear_box(replies)
		if not pending.is_empty():
			label(replies,"Söz sırası: "+str(chat.npc(int(pending.npc)).data.name))
			var answered: bool=chat.data().resolved.has("chat:"+str(pending.get("key","")))
			if answered: label(replies,"Bu ihtiyacı konuştunuz. Şimdi gerçek yardım sunabilir veya söz verebilirsin.")
			for index in range(0 if answered else pending.topic.answers.size()):
				var answer_index: int = index
				label(replies,str(pending.topic.answers[index].text))
				button(replies,"Bu yanıtı ver",func(): notice.text=chat.answer(answer_index).reason; refresh())
			var id: int = int(pending.npc)
			var person = chat.npc(id)
			label(replies,life.conversation_care.details(id))
			for kind in [str(pending.topic.get("need",""))]:
				if not life.conversation_care.needed(person,kind): continue
				var need: String = kind
				if not life.conversation_care.disclosed(id,need):
					button(replies,"İhtiyacını anlatmak ister misin?",func(): notice.text=life.conversation_care.disclose(id,need).reason; reply_signature=""; refresh())
					continue
				var deadline=SpinBox.new()
				deadline.min_value=1
				deadline.max_value=168
				deadline.value=24
				deadline.suffix=" saat içinde"
				replies.add_child(deadline)
				var caption: String = {"food":"Ekmek ver · 1 adet","health":"Uygun ilacı uygula","money":"Para ver · en fazla 5 altın"}[kind]
				if need=="money":
					var amount=SpinBox.new()
					amount.min_value=1
					amount.max_value=maxi(1,int(life.requests.describe(id).money))
					amount.value=minf(5,amount.max_value)
					amount.suffix=" altın"
					replies.add_child(amount)
					button(replies,"Seçtiğin miktarı ver · yanına yaklaş",func(): notice.text=life.conversation_care.help(id,"money",int(amount.value)).reason; reply_signature=""; refresh())
					button(replies,"Seçtiğin miktar ve süreyle söz ver",func(): notice.text=life.conversation_care.promise(id,"money",int(amount.value),int(deadline.value)).reason; refresh())
				else:
					button(replies,caption,func(): notice.text=life.conversation_care.help(id,need).reason; reply_signature=""; refresh())
					button(replies,"Seçilen sürede bir "+("öğün" if need=="food" else "bakım")+" sözü ver",func(): notice.text=life.conversation_care.promise(id,need,1,int(deadline.value)).reason; refresh())
			button(replies,"Söz sırasını bitir",func(): chat.finish_turn())
		else:
			for id in chat.waiting():
				var speaker_id: int = int(id)
				var person = chat.npc(speaker_id)
				var name_text: String = str(person.data.name) if life.state.data.known_people.get(str(person.data.uid),false) else "Bir ziyaretçi"
				button(replies,name_text+" · Söz ver",func(): notice.text=chat.give_floor(speaker_id).reason; refresh())
			if chat.waiting().is_empty(): label(replies,"Şu anda söz isteyen yok. Konuşman, gerçek ihtiyaçlar ve dinleyenin bilgisi soruları belirler.")
	page.editable = chat.data().topic=="own"
	var book: Dictionary = life.faith_books.data().books.get(chat.data().book,{})
	page.max_value = maxi(1,book.get("pages",[]).size())
	page.set_value_no_signal(int(chat.data().page)+1)
	clear_box(devices)
	for kind in ["megaphone","microphone","speaker"]:
		var key: String = kind
		var name_text: String = {"megaphone":"Megafon","microphone":"Mikrofon","speaker":"Hoparlör"}[key]
		if not life.community.installed(key):
			button(devices,name_text+" kur · "+{"megaphone":"15","microphone":"20","speaker":"30"}[key]+" altın",func(): notice.text=life.community.install(key).reason; refresh())
		else:
			var on: bool = life.broadcast_equipment.enabled(key)
			button(devices,name_text+(" · Açık → Kapat" if on else " · Kapalı → Aç"),func(): notice.text=life.broadcast_equipment.set_enabled(key,not on).reason; refresh())
			if key!="megaphone": button(devices,name_text+" · Yerini seç",func(): var outcome: Dictionary=life.broadcast_equipment.begin_move(key); notice.text=outcome.reason; life.game._toast(outcome.reason))
	summary_text.text = "SOHBET ÖZETİ\n\n"
	for event in chat.summary(): summary_text.text += str(event.text)+"\n\n"
	summary_text.text += "BEKLEYEN SÖZLER\n"
	for job in life.conversation_care.promises():
		if job.status!="pending": continue
		var profile: Dictionary = life.regions.profile(job.region,int(job.npc))
		summary_text.text += str(profile.get("name","Tanıdık"))+" · "+{"food":"yemek","health":"bakım","money":"para"}.get(job.kind,job.kind)+" · %d/%d ulaştı · kalan %d saat\n" % [int(job.get("delivered",0)),int(job.get("amount",1)),maxi(0,ceili((float(job.due)-life.state.now())/60.0))]
func game_redraw() -> void: life.game.v07_home.queue_redraw()
func update_range() -> void:
	life.broadcast_equipment.preview_mode = ["normal","megaphone","speaker"][mode.selected]
	life.broadcast_equipment.preview_volume = int(volume.value)
	game_redraw()
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and not event.pressed: dragging=false; resizing=false
	if visible and event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		hide()
		get_viewport().set_input_as_handled()
func _process(_delta: float) -> void:
	if visible and not life.game.inside_home: hide()
	if not visible: dragging=false; resizing=false; return
	var viewport_size := get_viewport_rect().size
	if dragging: position = original_position+get_global_mouse_position()-drag_origin
	if resizing: size = (original_size+get_global_mouse_position()-drag_origin).clamp(custom_minimum_size,viewport_size)
	position = position.clamp(Vector2.ZERO,(viewport_size-size).max(Vector2.ZERO))
