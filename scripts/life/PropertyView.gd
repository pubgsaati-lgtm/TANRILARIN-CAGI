extends RefCounted
const SKIN = preload("res://scripts/V08Skin.gd")
const HOUSE = preload("res://assets/objects/house_0.png")

func people(life, property: Dictionary, field: String) -> String:
	var names: Array[String] = []
	for identifier in property.get(field,[]):
		if int(identifier)==-1: names.append("Sen"); continue
		var person: Dictionary = life.regions.profile(property.region,int(identifier))
		var known: bool = life.state.data.known_people.get(str(person.get("uid","")),false)
		names.append(str(person.get("name","Köylü")) if known else "Tanımadığın köylü")
	return ", ".join(names) if not names.is_empty() else "Yok"

func title(life, property: Dictionary) -> String:
	if -1 in property.get("owners",[]): return str(property.name)
	for identifier in property.get("owners",[]):
		var person: Dictionary = life.regions.profile(property.region,int(identifier))
		if life.state.data.known_people.get(str(person.get("uid","")),false): return str(property.name)
	return "Köy evi" if property.get("built",false) else "Boş arsa"

func render(panel) -> void:
	var life = panel.life
	var selected: String = panel.context.get("property","")
	var available: Array[String] = []
	for identifier in life.state.data.properties:
		var property: Dictionary = life.state.data.properties[identifier]
		if property.region!=life.state.data.region_id: continue
		if property.has("secret_parent") and -1 not in property.owners: continue
		available.append(identifier)
	if available.is_empty(): panel.text(panel.body,"Bu bölgede bilinen mülk yok."); return
	if selected not in available: selected = available[0]
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation",18)
	panel.body.add_child(columns)
	var cards := VBoxContainer.new()
	cards.custom_minimum_size.x = 215
	columns.add_child(cards)
	for identifier in available:
		var property: Dictionary = life.state.data.properties[identifier]
		var card: Button = panel.button(cards,title(life,property)+"\n"+("Yakında" if life.properties.at_property(identifier) else "Uzakta"),func(): panel.open_page("properties",{"property":identifier}))
		card.icon = HOUSE
		card.expand_icon = true
		card.add_theme_constant_override("icon_max_width",60)
		card.custom_minimum_size = Vector2(215,82)
		card.clip_text = true
		card.modulate = Color("efca83") if identifier==selected else Color.WHITE
	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := SKIN.panel(Color("1b2028"),Color("665333"),1)
	for edge in ["left","right","top","bottom"]: style.set("content_margin_"+edge,14)
	frame.add_theme_stylebox_override("panel",style)
	columns.add_child(frame)
	var detail := VBoxContainer.new()
	detail.add_theme_constant_override("separation",14)
	frame.add_child(detail)
	var property: Dictionary = life.state.data.properties[selected]
	var picture := TextureRect.new()
	picture.texture = HOUSE
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(180,115)
	detail.add_child(picture)
	var heading: Label = panel.text(detail,title(life,property))
	heading.add_theme_font_size_override("font_size",24)
	panel.text(detail,"Sağlam" if int(property.damage)==0 else "Hasarlı · Onarım gerekiyor")
	for caption in ["Sahibi: "+people(life,property,"owners"),"Yaşayanlar: "+people(life,property,"residents"),"İşlem yapmak için binanın kapısına yaklaş. Tapu devri sakinleri evden çıkarmaz."]:
		var line: Label = panel.text(detail,caption)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var actions := VBoxContainer.new()
	detail.add_child(actions)
	var enter: Button = panel.button(actions,"İçeri gir",func(): panel.perform(func(): return life.enter(selected)))
	enter.disabled = not life.properties.at_property(selected) or not life.properties.can_enter(selected)
	if -1 in property.owners and property.built and not property.has("secret_parent"):
		panel.button(actions,"Ev bahçesi",func(): life.garden.show_plot(selected))
	if int(property.price)>0 and -1 not in property.owners:
		panel.button(actions,"Döşeli satın al · %d altın" % (int(property.price)+(9 if property.layout.is_empty() else 0)),func(): panel.confirmed("Döşeli satın al",func(): return life.properties.purchase(selected)))
		panel.button(actions,"Eşyasız satın al · %d altın" % int(property.price),func(): panel.confirmed("Eşyasız satın al",func(): return life.properties.purchase(selected,false)))
	if not property.built: panel.button(actions,"İnşa et · 10 odun / 5 taş",func(): panel.perform(func(): return life.properties.build(selected)))
	if int(property.damage)>0:
		panel.button(actions,"Onar · 5 odun / 2 taş",func(): panel.perform(func(): return life.properties.repair(selected)))
		if -1 in property.owners:
			for item in life.storage.items(selected):
				var name: String = life.catalog.entries.get(item,{}).get("name","Malzeme")
				panel.button(actions,"Enkazdan kurtar: "+name,func(): panel.perform(func(): return life.storage.recover(selected,item,1)))
	if not property.owners.is_empty() and -1 not in property.owners:
		panel.button(actions,"Bağış hakkında konuş",func(): panel.perform(func(): return life.properties.offer_donation(selected,int(property.owners[0]))))
		if property.has("offer"):
			panel.button(actions,"Bağışı kabul et",func(): panel.confirmed("Bağışı kabul et",func(): return life.properties.accept_donation(selected,property.offer)))
			panel.button(actions,"Eşyasız bağışı kabul et",func(): panel.confirmed("Eşyasız bağış",func(): return life.properties.accept_donation(selected,property.offer,false)))
