extends Control
## Fixed art-space coordinates preserve the approved PNG at every aspect ratio.
const ART = preload("res://assets/ui/platinum/community.png")
const BODY = preload("res://assets/fonts/SourceSans3.tres")
const TITLE = preload("res://assets/fonts/Cinzel.tres")
var panel
var canvas: Control
var doctrine: Control
var detail: Label
var detail_scroll: ScrollContainer
var card_descriptions: Array[Label] = []
var indicators: Array[Label] = []
var nav: Array[Button] = []
var declare: Button

func place(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size

func text_at(message: String, rect: Rect2, heading := false, font_size := 24) -> Label:
	var label := Label.new()
	label.text = message
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override("font",TITLE if heading else BODY)
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",Color("e9e4d6"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(label)
	place(label,rect)
	return label

func style_button(control: Button) -> void:
	control.add_theme_font_override("font",BODY)
	control.add_theme_font_size_override("font_size",20)
	control.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if control.tooltip_text.is_empty(): control.tooltip_text = control.text
	control.add_theme_color_override("font_color",Color("e9e4d6"))
	control.add_theme_color_override("font_disabled_color",Color("aaa99f"))
	for state in ["normal","disabled"]:
		control.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	for state in ["hover","pressed","focus","hover_pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.15,0.34,0.38,0.38)
		box.border_color = Color("b3d5d5")
		box.set_border_width_all(1)
		box.set_corner_radius_all(5)
		control.add_theme_stylebox_override(state,box)

func setup(owner_panel, old_layout: Control, _heading: Label) -> void:
	panel = owner_panel
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas = Control.new()
	canvas.name = "ArtCanvas"
	add_child(canvas)
	canvas.size = Vector2(1536,1024)
	var background := TextureRect.new()
	background.texture = ART
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(background)
	place(background,Rect2(0,0,1536,1024))
	old_layout.hide()
	text_at("K",Rect2(105,90,70,70),true,48).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text_at("KARAKUYU",Rect2(260,90,530,45),true,34)
	text_at("Topluluk ve Ayinler",Rect2(264,137,520,32),false,24)
	for i in range(3):
		var caption := text_at("",Rect2(858+i*217,96,175,65),false,23)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		indicators.append(caption)
	var titles := ["Öğreti","Köylüler / Hizipler","Kuyu / Konsey","Günlük / Vaaz","Kehanet / Ritüel","Katalog / Ayin"]
	for i in titles.size():
		var button := Button.new()
		button.text = titles[i]
		canvas.add_child(button)
		place(button,Rect2(53,273+i*94,222,65))
		style_button(button)
		button.pressed.connect(select_page.bind(i))
		nav.append(button)
	var close := Button.new()
	close.text = "×"
	canvas.add_child(close)
	place(close,Rect2(1486,17,43,43))
	style_button(close)
	close.pressed.connect(func(): panel.action_requested.emit("close",{}))
	close.tooltip_text = "Kapat · Esc"
	text_at("Esc · Kapat",Rect2(1300,965,180,30),false,20)
	panel.tabs.reparent(canvas)
	panel.tabs.tabs_visible = false
	panel.tabs.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	place(panel.tabs,Rect2(328,223,880,724))
	var theme := Theme.new()
	theme.default_font = BODY
	theme.default_font_size = 21
	panel.tabs.theme = theme
	apply_fonts(panel.tabs)
	# Preserve original OptionButtons and action connections, only move their presentation.
	doctrine = Control.new()
	canvas.add_child(doctrine)
	place(doctrine,Rect2(0,0,1536,1024))
	doctrine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var heading := text_at("Üç İlkeni Seç",Rect2(350,230,810,45),true,32)
	heading.reparent(doctrine)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var intro := text_at("Üç farklı ilke seç. İlan ettiğin öğreti kalıcıdır.",Rect2(350,278,810,30),false,23)
	intro.reparent(doctrine)
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in range(3):
		var option: OptionButton = panel.doctrine_choices[i]
		option.reparent(doctrine)
		for j in option.item_count:
			option.set_item_text(j,str(panel.SOCIETY.PRINCIPLES.values()[j]).split(" · ")[0])
		option.fit_to_longest_item = false
		place(option,Rect2(352+i*292,674,244,48))
		style_button(option)
		option.get_popup().add_theme_font_override("font",BODY)
		option.get_popup().add_theme_font_size_override("font_size",25)
		option.item_selected.connect(func(_index): refresh())
		var description := text_at("",Rect2(355+i*292,730,240,92),false,20)
		description.reparent(doctrine)
		card_descriptions.append(description)
	var original_page: Node = panel.tabs.get_child(0).get_child(0)
	for child in original_page.get_children():
		if child is Button: declare = child
	declare.reparent(doctrine)
	declare.text = "İLKELERİ İLAN ET"
	place(declare,Rect2(555,877,420,52))
	style_button(declare)
	detail_scroll = ScrollContainer.new()
	detail_scroll.name = "CouncilDetailScroll"
	detail_scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	canvas.add_child(detail_scroll)
	place(detail_scroll,Rect2(1243,373,255,553))
	detail = text_at("",Rect2(0,0,240,510),false,22)
	detail.reparent(detail_scroll)
	detail.custom_minimum_size.x = 235
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.clip_text = false
	panel.notice.reparent(canvas)
	place(panel.notice,Rect2(355,954,820,62))
	panel.notice.add_theme_font_override("font",BODY)
	panel.notice.add_theme_font_size_override("font_size",18)
	panel.notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.notice.clip_text = false
	panel.notice.tooltip_text = panel.notice.text
	panel.tabs.tab_changed.connect(select_page)
	resized.connect(fit_canvas)
	fit_canvas()
	select_page(0)

func apply_fonts(node: Node) -> void:
	if node is Control:
		node.add_theme_font_override("font",BODY)
		if node is Button:
			node.add_theme_font_size_override("font_size",19)
			node.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			if node.tooltip_text.is_empty(): node.tooltip_text = node.text
		elif node is Label:
			node.add_theme_font_size_override("font_size",20)
			# Preserve authored wrapping: compact HBox captions need their text width.
			node.clip_text = false
		else:
			node.add_theme_font_size_override("font_size",20)
	for child in node.get_children(): apply_fonts(child)

func fit_canvas() -> void:
	var ratio := minf(size.x/1536.0,size.y/1024.0)
	canvas.scale = Vector2.ONE*ratio
	canvas.position = (size-Vector2(1536,1024)*ratio)*0.5

func select_page(index: int) -> void:
	panel.tabs.current_tab = index
	panel.tabs.visible = index != 0
	doctrine.visible = index == 0
	# Opaque content surface hides the doctrine art for the other live pages.
	if index != 0:
		var box := StyleBoxFlat.new()
		box.bg_color = Color("101a21")
		box.content_margin_left = 18
		box.content_margin_right = 18
		box.content_margin_top = 18
		panel.tabs.add_theme_stylebox_override("panel",box)
	for i in nav.size():
		nav[i].add_theme_color_override("font_color",Color("a9e2e2") if i==index else Color("e9e4d6"))
	refresh()

func refresh() -> void:
	if not is_instance_valid(declare): return
	if panel.notice != null:
		panel.notice.tooltip_text = panel.notice.text
	var selected: Array[int] = []
	for i in range(3):
		var choice: OptionButton = panel.doctrine_choices[i]
		selected.append(choice.selected)
		card_descriptions[i].text = str(panel.SOCIETY.PRINCIPLES.values()[choice.selected]).split(" · ")[1]
	var distinct := selected[0]!=selected[1] and selected[0]!=selected[2] and selected[1]!=selected[2]
	var locked: bool = panel.doctrine_choices[0].disabled
	declare.disabled = locked or not distinct
	declare.text = "ÖĞRETİ İLAN EDİLDİ" if locked else "İLKELERİ İLAN ET"
	detail.text = "ÖĞRETİ\n\nİlkelerin davranışlarınla karşılaştırılır.\n\n" + ("İlan ettiğin ilkeler korunuyor." if locked else "Üç farklı ilke seç.\n\nÖnce T menüsünden topluluğunu kur.") + "\n\nSeçim kalıcıdır."
	if not distinct: detail.text += "\n\nAynı ilkeyi iki kez seçemezsin."
	if panel.tabs.current_tab != 0:
		detail.text = nav[panel.tabs.current_tab].text + "\n\n" + "Seçenekler mevcut köy durumuna göre güncellenir.\n\nBazı işlemler için ilgili kişiyle yüz yüze olmalısın."
	if panel.current_society != null:
		var society = panel.current_society
		indicators[0].text = "Konsey Güveni\n%d / 100" % society.council
		indicators[1].text = "Rakip Nüfuzu\n%d / 100" % society.rival
		indicators[2].text = "Toplantı İzni\n"+("Var" if society.permit else "Yok")
		if society.ban_until > society.game.day:
			detail.text += "\n\nVaaz yasağı: %d. güne kadar." % society.ban_until
