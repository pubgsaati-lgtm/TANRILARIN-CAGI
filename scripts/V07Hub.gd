extends Control
## V0.7 in-game management console. All gameplay mutations go through Game.
signal action_requested(action_name: String, payload: Dictionary)
var tabs: TabContainer
var book_title: LineEdit
var page_left: TextEdit
var page_right: TextEdit
var page_label: Label
var book_list: ItemList
var copies: SpinBox
var draft: Array[String] = ["",""]
var spread: int = 0
var title_input: LineEdit
var name_input: LineEdit
var robe: OptionButton
var target: OptionButton
var magic_target: OptionButton
var follower: OptionButton
var spell: OptionButton
var report: Label
var books: Array = []
var active_book_id: int = -1
var book_status: Label

func _button(parent: Node, label_text: String, callback: Callable) -> Button:
	var button: Button = Button.new()
	button.text = label_text
	button.custom_minimum_size = Vector2(0,36)
	button.add_theme_font_size_override("font_size",15)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _label(parent: Node, message: String) -> Label:
	var label_node: Label = Label.new()
	label_node.text = message
	label_node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label_node.add_theme_font_size_override("font_size",15)
	parent.add_child(label_node)
	return label_node

func _column(parent: Node) -> VBoxContainer:
	var node: VBoxContainer = VBoxContainer.new()
	node.add_theme_constant_override("separation",9)
	parent.add_child(node)
	return node

func _row(parent: Node) -> HBoxContainer:
	var node: HBoxContainer = HBoxContainer.new()
	node.add_theme_constant_override("separation",9)
	parent.add_child(node)
	return node

func _ready() -> void:
	name = "V07LivingWorldConsole"
	size = Vector2(1280,720)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var cover: ColorRect = ColorRect.new()
	cover.color = Color(0.015,0.020,0.023,0.97)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cover)
	var head: HBoxContainer = HBoxContainer.new()
	head.position = Vector2(75,26)
	head.size = Vector2(1130,44)
	add_child(head)
	var title: Label = _label(head,"TANRILARIN ÇAĞI  ·  V0.7 YAŞAYAN DÜNYA")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size",22)
	_button(head,"KAPAT (ESC)",func(): action_requested.emit("close",{}))
	tabs = TabContainer.new()
	tabs.position = Vector2(75,88)
	tabs.size = Vector2(1130,552)
	add_child(tabs)
	_build_book()
	_build_cult()
	_build_ritual()
	_build_home()
	report = _label(self,"B: kitap · T: tarikat · R: ritüel · H: ev · ESC: kapat")
	report.position = Vector2(86,661)
	report.size = Vector2(1100,38)

func _book_page_style() -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("e2cfaa")
	style.border_color = Color("876947")
	style.set_border_width_all(3)
	style.set_corner_radius_all(7)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	return style

func _make_parchment(parent: Node) -> TextEdit:
	var box: TextEdit = TextEdit.new()
	box.custom_minimum_size = Vector2(403,260)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	box.add_theme_stylebox_override("normal",_book_page_style())
	box.add_theme_color_override("font_color",Color("281f18"))
	box.add_theme_color_override("font_readonly_color",Color("281f18"))
	box.add_theme_font_size_override("font_size",16)
	parent.add_child(box)
	return box

func _build_book() -> void:
	var page: VBoxContainer = _column(tabs)
	page.name = "KİTAP YAZ"
	var head: HBoxContainer = _row(page)
	_label(head,"Kitabın adı")
	book_title = LineEdit.new()
	book_title.placeholder_text = "Örn: Küllerin Hakikati"
	book_title.custom_minimum_size.x = 450
	head.add_child(book_title)
	_button(head,"YENİ KİTAP",_new_book)
	var leafs: HBoxContainer = _row(page)
	page_left = _make_parchment(leafs)
	page_right = _make_parchment(leafs)
	var controls: HBoxContainer = _row(page)
	_button(controls,"◀ ÖNCEKİ SAYFALAR",func(): _turn_book(-2))
	page_label = _label(controls,"Sayfalar 1–2")
	_button(controls,"SONRAKİ SAYFALAR ▶",func(): _turn_book(2))
	_button(controls,"ESERİ TAMAMLA",_finish_book)
	var footer: HBoxContainer = _row(page)
	book_list = ItemList.new()
	book_list.custom_minimum_size = Vector2(390,88)
	book_list.item_selected.connect(_selected_book)
	footer.add_child(book_list)
	var printing: VBoxContainer = _column(footer)
	book_status = _label(printing,"Eserlerim ve kopyalarım")
	var copy_row: HBoxContainer = _row(printing)
	copies = SpinBox.new()
	copies.min_value = 1
	copies.max_value = 100
	copies.value = 3
	copies.custom_minimum_size.x = 110
	copy_row.add_child(copies)
	_button(copy_row,"BU ESERİN KOPYALARINI YAZ",_copy_book)
	_button(copy_row,"STAND KUR / DAĞIT",func(): action_requested.emit("stand",{"book_id":active_book_id}))

func _save_pages() -> void:
	while draft.size() <= spread+1:
		draft.append("")
	draft[spread] = page_left.text
	draft[spread+1] = page_right.text

func _show_pages() -> void:
	while draft.size() <= spread+1:
		draft.append("")
	page_left.text = draft[spread]
	page_right.text = draft[spread+1]
	page_label.text = "Sayfalar %d–%d" % [spread+1,spread+2]

func _turn_book(amount: int) -> void:
	_save_pages()
	spread = clampi(spread+amount,0,98)
	_show_pages()

func _new_book() -> void:
	draft = ["",""]
	spread = 0
	book_title.text = ""
	_show_pages()
	report.text = "Yeni kitap açıldı. Yazdığın metin tamamlayana kadar taslak olarak kalır."

func _finish_book() -> void:
	_save_pages()
	var pages: Array[String] = []
	for passage in draft:
		if not passage.strip_edges().is_empty():
			pages.append(passage.substr(0,7000))
	if pages.is_empty() or book_title.text.strip_edges().is_empty():
		report.text = "Kitabın bir adı ve en az bir dolu sayfası olmalı."
		return
	action_requested.emit("finish_book",{"title":book_title.text.strip_edges().substr(0,90),"pages":pages})
	_new_book()

func _selected_book(index: int) -> void:
	if index >= 0 and index < books.size():
		active_book_id = int(books[index].get("id",-1))
		book_status.text = "%s · stok %d" % [books[index].get("title",""),int(books[index].get("copies",0))]

func _copy_book() -> void:
	action_requested.emit("copy_book",{"book_id":active_book_id,"amount":int(copies.value)})

func _build_cult() -> void:
	var page: VBoxContainer = _column(tabs)
	page.name = "TARİKAT / MÜRİTLER"
	_label(page,"Tarikatını kur, isimlendir, özel kıyafetlerini seç ve mürit toplantısı yap.")
	var line: HBoxContainer = _row(page)
	_label(line,"Tarikat adı")
	name_input = LineEdit.new()
	name_input.custom_minimum_size.x = 400
	name_input.placeholder_text = "Tarikatının ismi..."
	line.add_child(name_input)
	_button(line,"TARİKAT KUR / İSMİNİ DEĞİŞTİR",func(): action_requested.emit("cult_name",{"name":name_input.text.strip_edges()}))
	var outfit: HBoxContainer = _row(page)
	_label(outfit,"Tarikat kıyafeti")
	robe = OptionButton.new()
	for item in ["Kül Cübbesi","Beyaz Cübbe","Siyah Cübbe","Bordo Cübbe","Altın Sarık","Gölge Pelerini"]:
		robe.add_item(item)
	outfit.add_child(robe)
	_button(outfit,"KIYAFETİ UYGULA",func(): action_requested.emit("outfit",{"index":robe.selected}))
	_label(page,"Sadakat: İlgili → Şüpheci → Bağlı → Âşık/Tutkulu → TAPIYOR")
	_label(page,"Toplantıda beyin yıkama komutu bağlılık artırabilir; mürit direnebilir, şüphelenebilir.")
	_button(page,"MÜRİTLERLE TOPLANTI · BEYİNLERİNİ YIKA",func(): action_requested.emit("brainwash",{}))
	var orders: HBoxContainer = _row(page)
	_label(orders,"Emir verilecek mürit")
	follower = OptionButton.new()
	follower.custom_minimum_size.x = 200
	orders.add_child(follower)
	_label(orders,"Hedef NPC")
	target = OptionButton.new()
	target.custom_minimum_size.x = 200
	orders.add_child(target)
	_button(page,"SEÇİLİ MÜRİDE HEDEFİ ÖLDÜR EMRİ VER",func(): action_requested.emit("assassination",{"follower":_id(follower),"target":_id(target)}))
	_label(page,"Müritler hedefe yürür, canlı kavga başlar; hedef kaçabilir, karşı koyabilir ve tanıklar ihbar edebilir.")

func _id(option: OptionButton) -> int:
	return option.get_selected_id() if option.selected >= 0 else -1

func _build_ritual() -> void:
	var page: VBoxContainer = _column(tabs)
	page.name = "BÜYÜ / RİTÜEL"
	_label(page,"Fantastik büyüler, gerçek NPC kişiliklerini ve sana duydukları duyguları etkiler.")
	_label(page,"Hedef NPC'yi seç. Mana bedeli büyü türüne bağlı.")
	magic_target = OptionButton.new()
	magic_target.custom_minimum_size = Vector2(330,38)
	page.add_child(magic_target)
	spell = OptionButton.new()
	for item in ["Rüyasına Gir · 15 Mana","Cin Musallatı · 30 Mana","Kehanet Göster · 22 Mana","Karanlık Ritüel · 40 Mana"]:
		spell.add_item(item)
	page.add_child(spell)
	_button(page,"BÜYÜYÜ UYGULA",func(): action_requested.emit("spell",{"spell":spell.selected,"target":_id(magic_target)}))
	_label(page,"Korku, merak ve inanç tepkileri herkeste aynı değil. Büyü kullanımı şüphe ve düşmanlığı da büyütebilir.")

func _build_home() -> void:
	var page: VBoxContainer = _column(tabs)
	page.name = "EV / YAŞAM"
	_label(page,"Karakuyu'da bir ev edin; yatağını, koltuğunu, masanı ve kitaplığını istediğin gibi yerleştir.")
	_label(page,"Ev almak 12 altın; inşa etmek 10 odun ve 5 taş. Oyuncunun evi köy merkezinin yakınındadır.")
	_button(page,"EV SATIN AL (12 ALTIN)",func(): action_requested.emit("home_buy",{}))
	_button(page,"EV İNŞA ET (10 ODUN + 5 TAŞ)",func(): action_requested.emit("home_build",{}))
	_button(page,"EVİME GİR / EŞYALARIMI DÜZENLE",func(): action_requested.emit("home_enter",{}))
	_label(page,"İçeride eşyalara tıklayıp sürükle; yatakta Uyu, koltukta Otur, şöminede Yak, sandıkta Aç.")
	_label(page,"Kitapların evindeki kitaplıkta da saklanabilir.")

func sync_state(state: Dictionary) -> void:
	name_input.text = str(state.get("cult_name",""))
	var outfit_index: int = clampi(int(state.get("outfit",0)),0,5)
	robe.select(outfit_index)
	follower.clear()
	target.clear()
	magic_target.clear()
	for item in state.get("npcs",[]):
		if bool(item.get("dead",false)):
			continue
		var id_value: int = int(item.get("id",-1))
		target.add_item(str(item.get("name","Köylü"))+" · "+str(item.get("stage","")),id_value)
		magic_target.add_item(str(item.get("name","Köylü"))+" · "+str(item.get("stage","")),id_value)
		if bool(item.get("follower",false)):
			follower.add_item(str(item.get("name","Mürit"))+" · "+str(item.get("stage","")),id_value)
	books = state.get("books",[]).duplicate(true)
	book_list.clear()
	active_book_id = -1
	for bk in books:
		book_list.add_item(str(bk.get("title","Adsız"))+" (stok: "+str(bk.get("copies",0))+")")
	report.text = str(state.get("report","V0.7 · Kitap ve tarikat yönetimi"))

func switch_tab(index: int) -> void:
	tabs.current_tab = clampi(index,0,tabs.get_tab_count()-1)

func draft_snapshot() -> Dictionary:
	_save_pages()
	return {"draft":draft.duplicate(),"spread":spread,"title":book_title.text}

func restore_draft(value: Dictionary) -> void:
	var stored: Array = value.get("draft",[])
	if stored.is_empty():
		_new_book()
		return
	draft.clear()
	for item in stored:
		draft.append(str(item))
	spread = clampi(int(value.get("spread",0)),0,98)
	if spread % 2 == 1:
		spread -= 1
	book_title.text = str(value.get("title",""))
	_show_pages()
