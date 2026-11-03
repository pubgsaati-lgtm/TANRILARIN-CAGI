extends PanelContainer
var life
var content: VBoxContainer
var feedback: Label
var scroller: ScrollContainer
var effects_label: Label
var fit_pending := false
# An active NPC conversation is docked AWAY from the actor's screen location.
var focus_actor: Node2D = null

func _ready() -> void:
	position = Vector2(335,100)
	custom_minimum_size = Vector2(610,140)
	var surface=preload("res://scripts/V08Skin.gd").panel()
	surface.content_margin_left=8
	surface.content_margin_right=8
	surface.content_margin_top=8
	surface.content_margin_bottom=8
	add_theme_stylebox_override("panel",surface)
	var menu_theme := Theme.new()
	menu_theme.default_font = preload("res://assets/fonts/SourceSans3.tres")
	menu_theme.default_font_size = 18
	theme = menu_theme
	scroller = ScrollContainer.new()
	scroller.custom_minimum_size = Vector2(590,120)
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroller)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation",6)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroller.add_child(content)
	content.minimum_size_changed.connect(queue_fit)
	z_index = 90
	hide()

func clear(title: String) -> void:
	focus_actor = null
	position = Vector2(335,100)
	scroller.custom_minimum_size.y = 120
	custom_minimum_size = Vector2(610,140)
	size = Vector2(610,140)
	scroller.scroll_vertical = 0
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	effects_label = null
	var heading := Label.new()
	heading.text = title
	heading.add_theme_font_override("font",preload("res://assets/fonts/Cinzel.tres"))
	heading.add_theme_font_size_override("font_size",21)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(heading)
	feedback = Label.new()
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback.custom_minimum_size.x = 570
	content.add_child(feedback)
	show()
	queue_fit()

func queue_fit() -> void:
	if fit_pending: return
	fit_pending = true
	call_deferred("fit_content")

func fit_content() -> void:
	fit_pending = false
	if not visible or content==null: return
	var viewport_size := get_viewport_rect().size
	var height := clampf(content.get_combined_minimum_size().y+20,140,minf(560,viewport_size.y-100))
	scroller.custom_minimum_size.y = height-20
	custom_minimum_size.y = height
	size = Vector2(610,height)
	# With a selected speaker, never place the dialogue window over their body.
	var dialog_width: float = 610.0
	var margin: float = 24.0
	var placed: Vector2 = Vector2((viewport_size.x-dialog_width)/2.0,maxf(40.0,(viewport_size.y-height)/2.0))
	if is_instance_valid(focus_actor) and viewport_size.x >= dialog_width+2.0*margin:
		var actor_screen: Vector2 = focus_actor.get_global_transform_with_canvas().origin
		var left: Rect2 = Rect2(Vector2(margin, maxf(65.0,(viewport_size.y-height)/2.0)),Vector2(dialog_width,height))
		var right: Rect2 = Rect2(Vector2(viewport_size.x-dialog_width-margin,left.position.y),Vector2(dialog_width,height))
		var actor_footprint: Rect2 = Rect2(actor_screen-Vector2(46.0,88.0),Vector2(92.0,125.0))
		var candidate: Rect2 = left if actor_screen.x>=viewport_size.x*0.5 else right
		if candidate.intersects(actor_footprint):
			candidate = right if candidate==left else left
		if candidate.intersects(actor_footprint):
			# Short displays can only fit centrally; move the dialog vertically.
			candidate.position = Vector2(candidate.position.x,clampf(actor_screen.y-height-105.0,40.0,maxf(40.0,viewport_size.y-height-24.0)))
		placed = candidate.position
	position = placed

func button(title: String, callback: Callable) -> Button:
	var control := Button.new()
	control.text = title
	preload("res://scripts/V08Skin.gd").button(control)
	control.add_theme_font_size_override("font_size",18)
	control.custom_minimum_size.y = 36
	control.clip_text = true
	control.tooltip_text = title
	control.pressed.connect(callback)
	content.add_child(control)
	return control

func result(callback: Callable) -> void:
	show_outcome(callback.call())

func show_outcome(outcome: Dictionary) -> void:
	feedback.text = str(outcome.get("dialogue",outcome.get("reason","")))
	var changes: Array[String] = []
	var effects: Dictionary = outcome.get("effects",{})
	for key in ["trust","loyalty"]:
		if int(effects.get(key,0))!=0: changes.append(("Güven" if key=="trust" else "Sadakat")+" %+d" % int(effects[key]))
	if not effects.is_empty():
		if effects_label==null:
			effects_label = Label.new()
			effects_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			effects_label.add_theme_color_override("font_color",Color("d9b878"))
			content.add_child(effects_label)
			content.move_child(effects_label,2)
		effects_label.text = "Sonuç · "+(" · ".join(changes) if not changes.is_empty() else "İlişki değerleri değişmedi.")
		effects_label.show()
	elif effects_label!=null: effects_label.hide()
	queue_fit()

func desk() -> void:
	clear("Yazı masası")
	button("İlk bölüm günlüğü / babamın mektubu · N",func(): life.first_chapter.show_journal())
	feedback.text = "Kitabını burada yazabilir ve düzenleyebilirsin. Yazım sürerken masanın yanında kal."
	button("Kitap yaz / kitaplarını aç · B",func(): hide(); life.game._open_v07(0))
	button("Kapat · Esc",hide)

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
		focus_actor = actor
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
	life.member_offers.menu(actor)
	life.village_scenes.menu(actor)
	focus_actor = actor
	feedback.text = life.personality.greeting(actor.data)
	for memory in actor.data.get("community_memories",[]):
		if str(memory.get("key","")).begins_with("care_ok:") or str(memory.get("key","")).begins_with("aid_") or str(memory.get("key","")).begins_with("direct_help:"):
			feedback.text += "\nDesteğini unutmadım. "+str(memory.get("text",""))
			break
	var status_row := HBoxContainer.new()
	content.add_child(status_row)
	for status in life.requests.status_details(actor.data):
		var icon := TextureRect.new()
		icon.texture = preload("res://scripts/life/StatusEffectsIcons.gd").texture(status.id)
		icon.custom_minimum_size = Vector2(28,28)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.tooltip_text = "%s · %s · Şiddet %d\n%s" % [status.name,status.duration_text,status.severity,status.description]
		status_row.add_child(icon)
	if life.first_chapter.reader_book(actor)>=0: button("Kitabım hakkında konuş",func(): life.first_chapter.show_reader(identifier))
	if not life.faith_books.question_for(actor).is_empty(): button("İnanç hakkındaki sorusunu dinle",func(): preload("res://scripts/life/FaithBooksPanel.gd").question(life.faith_books,identifier))
	for book_id in life.faith_books.data().books:
		if life.faith_books.data().books[book_id].kind=="sacred" and actor.data.get("read_books",{}).has(book_id):
			button("Öğretiye katılmayı teklif et · "+str(life.faith_books.data().books[book_id].title),func(): result(func(): return life.faith_books.join(identifier,int(book_id))))
	button("Uzun sohbet · geçmişini konuş",func(): narrative_menu(identifier))
	button("Ailesini ve evini sor",func(): result(func(): return life.narrative.family_info(identifier)))
	if life.narrative.sermon_question(actor):
		button("Son vaaz hakkında sorusunu dinle",func(): sermon_menu(identifier))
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
	button("Yardım, sözler ve kişisel teklifler",func(): personal_requests(identifier))
	button("Şimdilik görüşürüz · Esc",hide)

func narrative_menu(identifier: int) -> void:
	var actor = life.requests.npc(identifier)
	if not life.requests.nearby(actor) or not life.requests.known(actor): return
	clear(str(actor.data.name)+" · Uzun sohbet")
	focus_actor = actor
	var prior: Dictionary = life.narrative.data().dialogues.get(str(actor.data.uid),{})
	var stage: int = int(prior.get("stage",0))
	var last_day: int = int(prior.get("day",-1))
	feedback.text = "Aşama %d/3. Her yeni görüşme için başka bir oyun günü gerekir." % stage
	if last_day>=int(life.state.now()/1440):
		feedback.text += " Bugünkü sohbetinizi yaptınız."
	elif stage==0:
		button("Derdini dinle",func(): show_outcome(life.narrative.talk(identifier,"listen")))
	elif stage==1:
		button("Bunun nedenini sor",func(): show_outcome(life.narrative.talk(identifier,"ask")))
	elif stage==2:
		button("Önceki konuşmaya dön",func(): show_outcome(life.narrative.talk(identifier,"followup")))
	else:
		feedback.text += " Bu üç aşamalı konuşma tamamlandı; diğer sohbet seçenekleri açık."
	button("Köylüye dön",func(): person(identifier))

func sermon_menu(identifier: int) -> void:
	var actor = life.requests.npc(identifier)
	if not life.requests.nearby(actor) or not life.narrative.sermon_question(actor): return
	clear(str(actor.data.name)+" · Vaaz sonrası")
	focus_actor = actor
	feedback.text = str(life.narrative.data().post_sermon[str(actor.data.uid)].question)
	button("Düşüncelerini dinle",func(): show_outcome(life.narrative.answer_sermon(identifier,"listen")))
	button("Karşı çık, tartış",func(): show_outcome(life.narrative.answer_sermon(identifier,"argue")))
	button("Sonra konuşuruz",func(): person(identifier))

func personal_requests(identifier: int) -> void:
	var actor = life.requests.npc(identifier)
	if not life.requests.nearby(actor) or not life.requests.known(actor):
		show_outcome({"reason":"Bu konuşma için tanıdığın kişiyle yüz yüze gelmelisin."})
		return
	clear(str(actor.data.name)+" · Bir şey konuşalım")
	focus_actor = actor
	feedback.text = "Seni dinliyorum. Ne konuşmak istiyorsun?"
	button("Bir süre bana eşlik eder misin?",func(): result(func(): return life.escort.invite(identifier)))
	if life.escort.reserved(actor.data):
		button("Grup burada beklesin · F7",func(): result(func(): return life.escort.command("wait")))
		button("Grubu serbest bırak · F8",func(): result(func(): return life.escort.command("dismiss")))
	if int(actor.data.get("age",26))>=18:
		button("Seni daha yakından tanımak isterim",func(): result(func(): return life.relationships.propose(identifier)))
	if str(life.relationships.data().partner_uid)==str(actor.data.uid):
		button("İlişkimizi bitirmek istiyorum",func(): result(func(): return life.relationships.separate()))
	var need: Dictionary = life.requests.describe(identifier)
	for kind in life.stories.TITLES:
		var quest: Dictionary = life.stories.data().get(life.stories.key(identifier,kind),{})
		if quest.is_empty():
			var offered: bool = (kind=="aid" and (int(need.money)>0 or int(need.food)>0)) or (kind=="heal" and need.health) or (kind=="mediate" and int(actor.data.get("hostility",0))>=30) or (kind in ["hauling","prayer"] and str(actor.data.uid) in life.civic_links.officials().values())
			if offered: button("Söz ver: "+life.stories.TITLES[kind],func(): result(func(): return life.stories.accept(identifier,kind)))
		elif quest.status=="active":
			if kind=="mediate": button("Aramızdaki gerilimi konuşalım",func(): result(func(): return life.stories.mediate(identifier)))
			button("Verdiğim sözü konuşalım: "+life.stories.TITLES[kind],func(): result(func(): return life.stories.claim(identifier,kind)))
	if need.health and life.knowledge.knows("spell.heal"):
		button("Şifa uygula · 10 mana + 1 ot",func(): result(func(): return life.effects.cast("spell.heal",{"npc":identifier},true)))
	if actor.data.get("life_statuses",{}).has("disability") and life.knowledge.knows("miracle"):
		button("Mucizevi şifa · 50 İlahi + 100 altın + 10 ot",func(): result(func(): return life.powers.miracle(identifier)))
	if life.career.is_official(identifier):
		var eligibility: Dictionary = life.career.eligibility(identifier)
		var application := button("İmamlık görevini konuş",func(): result(func(): return life.career.accept(identifier)))
		application.disabled = not eligibility.ok
		application.tooltip_text = str(eligibility.reason)
	if int(actor.data.get("trust",0))>=int(life.tuning.config.storage.gift_trust) and int(actor.data.get("gift_day",-1))<life.game.day:
		for item in actor.data.get("personal_stock",{}):
			if int(actor.data.personal_stock[item])>int(life.tuning.config.storage.gift_keep):
				button("Teklif ettiği hediyeyi al: "+str(life.catalog.entries.get(item,{}).get("name",item)),func(): result(func(): return life.storage.gift(identifier,item)))
	button("Sohbete dön",func(): person(identifier))
	button("Görüşürüz · Esc",hide)

func shop(identifier: String) -> void:
	var entry: Dictionary = life.catalog.entries.get(identifier,{})
	if entry.is_empty(): return
	clear(str(entry.name))
	var seller = life.visits.seller(identifier)
	if seller!=null and life.state.data.region_id=="karakuyu" and life.chapter.TITLES.has(int(seller.data.id)):
		button("Satıcıyla konuş",func(): person(int(seller.data.id)))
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
