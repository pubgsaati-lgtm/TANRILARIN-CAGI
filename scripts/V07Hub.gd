extends Control
## V0.7 in-game management console. All gameplay mutations go through Game.
signal action_requested(action_name: String, payload: Dictionary)
const SKIN := preload("res://scripts/V08Skin.gd")
const BOOK_ART := preload("res://scripts/V08BookChrome.gd")
const ICONS := preload("res://scripts/HudIcons.gd")
var tabs: TabContainer
var book_kind: OptionButton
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
var cult_button: Button
var cult_notice: Label
var robe: OptionButton
var target: OptionButton
var magic_target: OptionButton
var follower: OptionButton
var spell: OptionButton
var report: Label
var books: Array = []
var active_book_id: int = -1
var book_status: Label
var spell_button: Button
var spell_hint: Label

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
	if parent is HBoxContainer:
		label_node.custom_minimum_size.x = 140
		label_node.autowrap_mode = TextServer.AUTOWRAP_OFF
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
	name = "ASTRA_V09_GothicBookAndCult"
	size = Vector2(1280,720)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var cover: ColorRect = ColorRect.new()
	cover.color = Color("0b0d10")
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cover)
	var rim: PanelContainer=PanelContainer.new()
	rim.position=Vector2(16,8);rim.size=Vector2(1248,702)
	rim.add_theme_stylebox_override("panel",SKIN.panel(Color("121417"),SKIN.GOLD,3))
	rim.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(rim)
	var title: Label=Label.new()
	title.text="✺  TANRILARIN ÇAĞI"
	title.position=Vector2(38,23);title.size=Vector2(460,38)
	title.add_theme_font_size_override("font_size",26)
	title.add_theme_color_override("font_color",SKIN.GOLD_LIGHT)
	add_child(title)
	var caption: Label=Label.new()
	caption.text="KARAKUYU · ÖĞRETİLER VE SIRLAR ARŞİVİ"
	caption.position=Vector2(500,38);caption.size=Vector2(510,27)
	caption.add_theme_color_override("font_color",SKIN.MUTED)
	caption.add_theme_font_size_override("font_size",14)
	add_child(caption)
	var close_button: Button=_button(self,"✖  KAPAT (ESC)",func(): action_requested.emit("close",{}))
	close_button.position=Vector2(1071,25);close_button.size=Vector2(162,41)
	tabs=TabContainer.new()
	tabs.position=Vector2(43,86);tabs.size=Vector2(1194,553)
	tabs.add_theme_stylebox_override("panel",SKIN.panel(Color("15171a"),Color("785532"),2))
	tabs.add_theme_stylebox_override("tab_selected",SKIN.panel(Color("553021"),SKIN.GOLD,2))
	tabs.add_theme_stylebox_override("tab_unselected",SKIN.panel(Color("1c1d20"),Color("795136"),1))
	tabs.add_theme_color_override("font_selected_color",SKIN.GOLD_LIGHT)
	tabs.add_theme_color_override("font_unselected_color",SKIN.MUTED)
	tabs.add_theme_font_size_override("font_size",15)
	add_child(tabs)
	_build_book()
	_build_cult()
	_build_ritual()
	_build_home()
	report=_label(self,"Astra toplum sistemi · B kitap, J topluluk, T tarikat · ESC kapat")
	report.position=Vector2(64,661);report.size=Vector2(1100,28)
	SKIN.decorate_tree(self)
	SKIN.tabs(tabs)
	page_label.add_theme_color_override("font_color",SKIN.GOLD_LIGHT)
	title.add_theme_color_override("font_color",SKIN.GOLD_LIGHT)
	caption.add_theme_color_override("font_color",SKIN.MUTED)
	SKIN.edit(book_title,false)
	SKIN.edit(page_left,true)
	SKIN.edit(page_right,true)
	page_left.add_theme_font_size_override("font_size",17)
	page_right.add_theme_font_size_override("font_size",17)
	page_left.add_theme_stylebox_override("normal",_book_page_style())
	page_right.add_theme_stylebox_override("normal",_book_page_style())
	report.add_theme_color_override("font_color",SKIN.GOLD_LIGHT)
	SKIN.button(close_button)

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
	# Absolute book geometry keeps Turkish labels HORIZONTAL, never one-character columns.
	var page: Control=Control.new()
	page.name="▤  KİTAP YAZ"
	page.custom_minimum_size=Vector2(1115,514)
	page.mouse_filter=Control.MOUSE_FILTER_PASS
	tabs.add_child(page)
	var art: Control=BOOK_ART.new()
	art.position=Vector2(13,0)
	page.add_child(art)
	book_kind=OptionButton.new()
	book_kind.position=Vector2(700,44)
	book_kind.size=Vector2(360,36)
	for label in ["Genel eser","Dinî kitap","Kutsal kitap (kendi öğretin)"]: book_kind.add_item(label)
	page.add_child(book_kind)
	book_title=LineEdit.new()
	book_title.position=Vector2(118,95)
	book_title.size=Vector2(373,38)
	book_title.placeholder_text="Örn: Küllerin Hakikati"
	page.add_child(book_title)
	var fresh: Button=_button(page,"✎  YENİ KİTAP",_new_book)
	fresh.position=Vector2(505,95);fresh.size=Vector2(152,38)
	var scribe_button: Button = _button(page,"KÂTİBE NÜSHA YAZDIR · 2 ALTIN/ADET",func(): action_requested.emit("scribe_copy",{"book_id":active_book_id,"amount":int(copies.value)}))
	scribe_button.position = Vector2(665,95)
	scribe_button.size = Vector2(395,38)
	scribe_button.tooltip_text = "Seçtiğin kitabın 1–8 kopyası, çalışan köy kâtibi tarafından 1 oyun gününde üretilir."
	page_left=_make_parchment(page)
	page_left.custom_minimum_size=Vector2.ZERO
	page_left.position=Vector2(83,172);page_left.size=Vector2(446,202)
	page_right=_make_parchment(page)
	page_right.custom_minimum_size=Vector2.ZERO
	page_right.position=Vector2(613,172);page_right.size=Vector2(453,202)
	var previous: Button=_button(page,"◀  ÖNCEKİ",func(): _turn_book(-2))
	previous.position=Vector2(79,389);previous.size=Vector2(176,36)
	page_label=_label(page,"Sayfalar 1–2")
	page_label.position=Vector2(286,393);page_label.size=Vector2(198,25)
	page_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var next: Button=_button(page,"SONRAKİ  ▶",func(): _turn_book(2))
	next.position=Vector2(489,389);next.size=Vector2(174,36)
	var finish: Button=_button(page,"✦  ESERİ TAMAMLA",_finish_book)
	finish.position=Vector2(868,389);finish.size=Vector2(200,36)
	book_list=ItemList.new()
	book_list.position=Vector2(85,449);book_list.size=Vector2(362,63)
	book_list.item_selected.connect(_selected_book)
	page.add_child(book_list)
	book_status=_label(page,"ESERLERİM · BASKI ARŞİVİ")
	book_status.position=Vector2(475,446);book_status.size=Vector2(360,24)
	copies=SpinBox.new();copies.position=Vector2(476,476);copies.size=Vector2(97,34)
	copies.min_value=1;copies.max_value=100;copies.value=3
	page.add_child(copies)
	var copy_button: Button=_button(page,"KOPYALARINI YAZ",_copy_book)
	copy_button.position=Vector2(582,474);copy_button.size=Vector2(207,37)
	var stand_button: Button=_button(page,"KİTAP STANDI KUR",func(): action_requested.emit("stand",{"book_id":active_book_id}))
	stand_button.position=Vector2(805,474);stand_button.size=Vector2(263,37)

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
	action_requested.emit("finish_book",{"title":book_title.text.strip_edges().substr(0,90),"pages":pages,"faith_kind":["general","religious","sacred"][book_kind.selected]})

func _selected_book(index: int) -> void:
	if index >= 0 and index < books.size():
		active_book_id = int(books[index].get("id",-1))
		book_status.text = "%s · stok %d" % [books[index].get("title",""),int(books[index].get("copies",0))]

func _copy_book() -> void:
	action_requested.emit("copy_book",{"book_id":active_book_id,"amount":int(copies.value)})

func _build_cult() -> void:
	var page: VBoxContainer = _column(tabs)
	page.name = "TARİKAT & MÜRİTLER"
	_label(page,"Tarikatını kur, isimlendir, özel kıyafetlerini seç ve mürit toplantısı yap.")
	var line: HBoxContainer = _row(page)
	_label(line,"Tarikat adı")
	name_input = LineEdit.new()
	name_input.custom_minimum_size.x = 400
	name_input.placeholder_text = "Tarikatının ismi..."
	line.add_child(name_input)
	cult_button = _button(line,"TARİKAT KUR / İSMİNİ DEĞİŞTİR",func(): action_requested.emit("cult_name",{"name":name_input.text.strip_edges()}))
	cult_notice = _label(page,"Tarikat kurmak için hocalık görevini kabul etmelisin.")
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
	page.name = "BÜYÜ & RİTÜEL"
	_label(page,"Fantastik büyüler, gerçek NPC kişiliklerini ve sana duydukları duyguları etkiler.")
	_label(page,"Hedef NPC'yi seç. Mana bedeli büyü türüne bağlı.")
	magic_target = OptionButton.new()
	magic_target.custom_minimum_size = Vector2(330,38)
	page.add_child(magic_target)
	spell = OptionButton.new()
	for item in ["Rüyasına Gir · 15 Mana","Cin Musallatı · 30 Mana","Kehanet Göster · 22 Mana","Karanlık Ritüel · 40 Mana"]:
		spell.add_item(item)
		spell.set_item_icon(spell.item_count-1,ICONS.texture(["prophecy","spell","offering","ritual"][spell.item_count-1]))
	page.add_child(spell)
	spell_button = _button(page,"BÜYÜYÜ UYGULA",func(): action_requested.emit("spell",{"spell":_id(spell),"target":_id(magic_target)}))
	spell_hint = _label(page,"")
	_label(page,"Korku, merak ve inanç tepkileri herkeste aynı değil. Büyü kullanımı şüphe ve düşmanlığı da büyütebilir.")

func _build_home() -> void:
	var page: VBoxContainer = _column(tabs)
	page.name = "EV & YAŞAM"
	_label(page,"TAŞ VE AHŞAP EV · Yeni örnek ev: koyu kiremit, taş duvarlar ve sıcak bir iç mekân.")
	_label(page,"Ev almak 12 altın; inşa etmek 10 odun ve 5 taş. Oyuncunun evi köy merkezinin yakınındadır.")
	_button(page,"EV SATIN AL (12 ALTIN)",func(): action_requested.emit("home_buy",{}))
	_button(page,"EV İNŞA ET (10 ODUN + 5 TAŞ)",func(): action_requested.emit("home_build",{}))
	_button(page,"EVİME GİR / EŞYALARIMI DÜZENLE",func(): action_requested.emit("home_enter",{}))
	_label(page,"İçeride WASD / oklarla yürü; eşyaya yaklaş ve E ile kullan. F düzenleme modunda eşyaları sürükle, R ile döndür. Kapıda E veya ESC ile çık.")
	_label(page,"Kitapların evindeki kitaplıkta da saklanabilir.")

func sync_state(state: Dictionary) -> void:
	cult_button.disabled = not bool(state.get("cult_allowed",false))
	cult_notice.visible = cult_button.disabled
	name_input.text = str(state.get("cult_name",""))
	var outfit_index: int = clampi(int(state.get("outfit",0)),0,5)
	robe.select(outfit_index)
	follower.clear()
	target.clear()
	magic_target.clear()
	spell.clear()
	var spell_names := ["Rüyasına Gir · 15 Mana","Cin Musallatı · 30 Mana","Kehanet Göster · 22 Mana","Karanlık Ritüel · 40 Mana"]
	for index in range(4):
		if "legacy."+str(index) in state.get("learned",[]): spell.add_item(spell_names[index],index)
	for item in state.get("npcs",[]):
		if bool(item.get("dead",false)):
			continue
		var id_value: int = int(item.get("id",-1))
		target.add_item(str(item.get("name","Köylü"))+" · "+str(item.get("stage","")),id_value)
		magic_target.add_item(str(item.get("name","Köylü")),id_value)
		if bool(item.get("follower",false)):
			follower.add_item(str(item.get("name","Mürit"))+" · "+str(item.get("stage","")),id_value)
	spell_button.disabled = spell.item_count==0 or magic_target.item_count==0
	spell_hint.text = "Henüz bu büyüleri öğrenmedin. Evindeki kitapları oku; öğrendiklerini Karakter → Dersler / Kitaplık bölümünden incele." if spell.item_count==0 else ("Önce bir köylüyle tanış." if magic_target.item_count==0 else "Yalnızca tanıştığın kişiler listelenir.")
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
	return {"draft":draft.duplicate(),"spread":spread,"title":book_title.text,"faith_kind":book_kind.selected}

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
	book_kind.select(clampi(int(value.get("faith_kind",0)),0,2))
	_show_pages()
