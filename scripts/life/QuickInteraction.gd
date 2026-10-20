extends PanelContainer
var life
var content: VBoxContainer
var feedback: Label

func _ready() -> void:
	position = Vector2(335,180)
	custom_minimum_size = Vector2(610,320)
	add_theme_stylebox_override("panel",preload("res://scripts/V08Skin.gd").panel())
	content = VBoxContainer.new()
	add_child(content)
	z_index = 90
	hide()

func clear(title: String) -> void:
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	var heading := Label.new()
	heading.text = title
	content.add_child(heading)
	feedback = Label.new()
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback.custom_minimum_size.x = 590
	content.add_child(feedback)
	show()

func button(title: String, callback: Callable) -> void:
	var control := Button.new()
	control.text = title
	preload("res://scripts/V08Skin.gd").button(control)
	control.pressed.connect(callback)
	content.add_child(control)

func result(callback: Callable) -> void:
	feedback.text = str(callback.call().get("reason",""))

func person(identifier: int) -> void:
	var actor = life.requests.npc(identifier)
	if actor==null: return
	if not life.requests.nearby(actor): return
	if not life.requests.known(actor):
		clear("Tanımadığın köylü")
		feedback.text = "Henüz tanışmadınız."
		button("Selam ver ve tanış",func():
			var outcome: Dictionary = life.requests.introduce(identifier)
			if outcome.ok: person(identifier)
			else: feedback.text = outcome.reason)
		button("Şimdi değil · Esc",func(): life.calls.dismiss(identifier); hide())
		return
	clear(str(actor.data.name))
	feedback.text = life.personality.greeting(actor.data)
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
	for item in entry.get("goods",{}):
		var stock: int = int(life.state.data.shops.get(identifier,{}).get("stock",{}).get(item,0))
		button("%s · %d altın · stok %d · 1 adet al" % [life.catalog.entries.get(item,{}).get("name",item),int(entry.goods[item].buy),stock],func(): result(func(): return life.economy.buy(identifier,item,1)))
	button("Toplu alışveriş / satış",func(): hide(); life.open("shops",{"shop":identifier}))
	button("Kapat · Esc",hide)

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
			if event.keycode in [KEY_TAB,KEY_ENTER,KEY_SPACE,KEY_UP,KEY_DOWN]: return
		get_viewport().set_input_as_handled()
