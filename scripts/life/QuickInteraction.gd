extends PanelContainer
var life
var content: VBoxContainer
var feedback: Label
var scroller: ScrollContainer

func _ready() -> void:
	position = Vector2(335,100)
	custom_minimum_size = Vector2(610,510)
	var surface=preload("res://scripts/V08Skin.gd").panel()
	surface.content_margin_left=8
	surface.content_margin_right=8
	surface.content_margin_top=8
	surface.content_margin_bottom=8
	add_theme_stylebox_override("panel",surface)
	var menu_theme := Theme.new()
	menu_theme.default_font = preload("res://assets/fonts/SourceSans3.tres")
	menu_theme.default_font_size = 19
	theme = menu_theme
	scroller = ScrollContainer.new()
	scroller.custom_minimum_size = Vector2(590,490)
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroller)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation",6)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroller.add_child(content)
	z_index = 90
	hide()

func clear(title: String) -> void:
	position = Vector2(335,100)
	scroller.custom_minimum_size.y = 490
	custom_minimum_size = Vector2(610,510)
	size = Vector2(610,510)
	scroller.scroll_vertical = 0
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	var heading := Label.new()
	heading.text = title
	heading.add_theme_font_override("font",preload("res://assets/fonts/Cinzel.tres"))
	heading.add_theme_font_size_override("font_size",24)
	content.add_child(heading)
	feedback = Label.new()
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback.custom_minimum_size.x = 590
	content.add_child(feedback)
	show()

func button(title: String, callback: Callable) -> Button:
	var control := Button.new()
	control.text = title
	preload("res://scripts/V08Skin.gd").button(control)
	control.pressed.connect(callback)
	content.add_child(control)
	return control

func result(callback: Callable) -> void:
	feedback.text = str(callback.call().get("reason",""))

func desk() -> void:
	clear("Yazı masası")
	feedback.text = "Kitabını burada yazabilir ve düzenleyebilirsin. Yazım sürerken masanın yanında kal."
	button("Kitap yaz / kitaplarını aç · B",func(): hide(); life.game._open_v07(0))
	button("Kapat · Esc",hide)
	scroller.custom_minimum_size.y = 180
	custom_minimum_size.y = 200
	size.y = 200

func person(identifier: int) -> void:
	var actor = life.requests.npc(identifier)
	if actor==null: return
	if not life.requests.nearby(actor): return
	if not life.game.inside_home:
		var direction: Vector2 = life.game.player.position-actor.position
		actor.facing = (2 if direction.x>0 else 1) if absf(direction.x)>absf(direction.y) else (0 if direction.y>0 else 3)
		actor.sprite.frame = actor.facing*4

	if not life.requests.known(actor):
		clear("Tanımadığın köylü")
		feedback.text = life.personality.greeting(actor.data)
		button("Selam ver ve tanış",func():
			var outcome: Dictionary = life.requests.introduce(identifier)
			if outcome.ok:
				person(identifier)
				feedback.text = "Ben %s. Mesleğim: %s.\n%s" % [actor.data.name,actor.data.get("job","Köylü"),life.personality.greeting(actor.data)]
			else: feedback.text = outcome.reason)
		button("Şimdi değil · Esc",func(): life.calls.dismiss(identifier); hide())
		return
	clear(str(actor.data.name))
	feedback.text = life.personality.greeting(actor.data)
	var status_row := HBoxContainer.new()
	content.add_child(status_row)
	for status in life.requests.status_details(actor.data):
		var icon := TextureRect.new()
		icon.texture = preload("res://scripts/life/StatusEffectsIcons.gd").texture(status.id)
		icon.custom_minimum_size = Vector2(28,28)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.tooltip_text = "%s · %s · Şiddet %d\n%s" % [status.name,status.duration_text,status.severity,status.description]
		status_row.add_child(icon)
	if life.get("dialogue")!=null: button("Bağlama göre sohbet",func(): life.dialogue.show_person(identifier))
	if life.get("doctrine")!=null:
		if identifier==8 and life.state.data.region_id=="karakuyu": button("Handa şarap · 3 altın",func(): result(func(): return life.doctrine.buy_wine(identifier)))
		var question: Dictionary = life.doctrine.data().questions.get(str(actor.data.uid),{})
		if not question.is_empty() and not question.get("answered",false):
			feedback.text += "\n"+str(question.text)
			button("Soruyu dürüstçe yanıtla",func(): result(func(): return life.doctrine.answer(identifier,"honest")))
			button("Soruyu geçiştir",func(): result(func(): return life.doctrine.answer(identifier,"evade")))
	if life.state.data.region_id=="karakuyu" and life.chapter.TITLES.has(identifier):
		button("Köy hikâyesi · "+str(life.chapter.TITLES[identifier]),func(): life.chapter.show_person(identifier))
	button("Araştırma ipucu sor",func(): result(func(): return life.arcane.teacher(identifier)))
	for choice in ["listen","values","demand"]:
		var caption: String = {"listen":"Derdini dinle","values":"İnancını konuş","demand":"Bağlılık iste"}[choice]
		button(caption,func(): result(func(): return life.seat_conversations.talk(identifier,choice) if life.seat_conversations.can_talk(identifier) else life.personality.converse(identifier,choice)))
	var need: Dictionary = life.requests.describe(identifier)
	if life.game.story_step==1 and life.state.data.region_id=="karakuyu" and identifier in [0,1] and not life.game.inside_home and identifier not in life.game.helped_residents:
		button("İlk yardım görevi · 3 odun / 5 altın",func(): life.game._talk(actor); hide())
	if int(need.money)>0:
		var amount := mini(5,int(need.money))
		button("%d altın yardım et" % amount,func(): result(func(): return life.requests.aid(identifier,"coins",amount)))
	if int(need.food)>0: button("Bir ekmek ver",func(): result(func(): return life.requests.aid(identifier,"food.bread",1)))
	button("Sözler / ayrıntılar",func(): hide(); life.open("people",{"npc":identifier}))
	button("Şimdilik görüşürüz · Esc",hide)

func shop(identifier: String) -> void:
	var entry: Dictionary = life.catalog.entries.get(identifier,{})
	if entry.is_empty(): return
	clear(str(entry.name))
	var seller = life.visits.resident(life.visits.shop_door(identifier))
	if seller!=null and life.state.data.region_id=="karakuyu" and life.chapter.TITLES.has(int(seller.data.id)):
		button("Dükkân sahibiyle konuş",func(): person(int(seller.data.id)))
	var access: Dictionary = life.visits.shop_access(identifier)
	feedback.text = "Altın: %d · Ürün seçerek 1 adet satın alabilirsin." % life.game.coins if access.ok else str(access.reason)
	for item in entry.get("goods",{}):
		var stock: int = int(life.state.data.shops.get(identifier,{}).get("stock",{}).get(item,0))
		var price: int = int(entry.goods[item].buy)
		var reason := ""
		if not access.ok: reason = str(access.reason)
		elif not life.visits.shop_door(identifier).is_empty() and not life.visits.trade_access(identifier): reason = "Önce içeri girip satıcıya yaklaş."
		elif stock<=0: reason = "Stok tükendi."
		elif life.game.coins<price: reason = "Altın yetersiz: %d altın gerekiyor." % price
		var caption: String = "%s · %d altın · stok %d" % [life.catalog.entries.get(item,{}).get("name",item),price,stock]
		var control := button(caption+(" · "+reason if not reason.is_empty() else " · Satın al"),buy_item.bind(identifier,str(item)))
		control.disabled = not reason.is_empty()
		control.tooltip_text = reason
	button("Toplu alışveriş / satış",func(): hide(); life.open("shops",{"shop":identifier}))
	button("Kapat · Esc",hide)

func buy_item(identifier: String, item: String) -> void:
	var outcome: Dictionary = life.economy.buy(identifier,item,1)
	shop(identifier)
	feedback.text = str(outcome.reason)+" · Altın: %d" % life.game.coins

func stove() -> void:
	clear("Ocak · Tarifler ve malzemeler")
	button("Ateşi yak / söndür",func(): life.game._v07_home_action("fire",{}); feedback.text = "Ocak yanıyor." if life.game.fire_lit else "Ocak söndü.")
	for identifier in life.catalog.entries:
		var recipe: Dictionary = life.catalog.entries[identifier]
		if recipe.get("kind")!="recipe": continue
		button("%s · %s + 1 odun · %d dakika" % [recipe.name,str(recipe.inputs),int(recipe.minutes)],func(): result(func(): return life.needs.cook(identifier,life.home_id)))
	button("Kapat · Esc",hide)

func _input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed:
		if event.keycode==KEY_ESCAPE: hide()
		else:
			var focus := get_viewport().gui_get_focus_owner()
			if focus is LineEdit or focus is TextEdit: return
			if event.keycode in [KEY_TAB,KEY_ENTER,KEY_SPACE,KEY_UP,KEY_DOWN]: return
		get_viewport().set_input_as_handled()
