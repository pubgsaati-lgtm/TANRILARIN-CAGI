extends RefCounted
const ICONS = preload("res://scripts/HudIcons.gd")

func render(panel) -> void:
	var life = panel.life
	var rewards = life.career.rewards
	if rewards.data().granted:
		panel.text(panel.body,"ANAHTARLIK · İmam Dergâhı — kalıcı kullanım hakkı")
		panel.text(panel.body,"Cübbe ve sarık · "+("Üzerinde" if rewards.equipped() else "Çantanda")+" | Eski kıyafetlerin saklanıyor")
		panel.button(panel.body,"Eski kıyafetleri giy" if rewards.equipped() else "Cübbe ve sarığı giy",func(): panel.perform(func(): return rewards.equip(not rewards.equipped())))
	var inherited=preload("res://scripts/life/InheritedLodge.gd").identifier(life)
	if not inherited.is_empty():
		var key=panel.button(panel.body,"ANAHTARLIK · Babamın dergâhının anahtarı",func(): panel.notice.text="Babandan kalan dergâh senin. M ile haritada bulabilir, kapıda E ile içeri girebilirsin.")
		key.icon=ICONS.texture("key")
	var items: Array[String] = []
	for identifier in life.catalog.entries:
		var entry: Dictionary = life.catalog.entries[identifier]
		if entry.kind!="item": continue
		if panel.context.get("food_only",false) and not entry.has("nutrition"): continue
		var stored := int(life.state.data.depots.get(life.home_id,{}).get(identifier,0)) if life.game.inside_home and panel.context.get("storage",false) else 0
		if life.economy.count(identifier)+stored>0: items.append(identifier)
	panel.library_view.inventory(panel)
	# Quest keys are kept separate from merchant stock; cannot sell or duplicate.
	if life.game.inherited_key_pending or life.game.inherited_key_on_ring:
		var key_row := HBoxContainer.new()
		panel.body.add_child(key_row)
		var label: String = "ANAHTARLIK · Baba yadigârı anahtar" if life.game.inherited_key_on_ring else "GÖREV EŞYASI · Baba yadigârı anahtar"
		var entry: Button = panel.button(key_row,label,func():
			panel.notice.text = "Anahtar yanında. Baba yadigârı eve gidip E ile kullan." if life.game.inherited_key_pending else "Bu anahtar kalıcı anahtarlığında; satılamaz veya depoya konamaz."
		)
		entry.icon = ICONS.texture("key")
		entry.tooltip_text = "Babandan kalan evin anahtarı. Kilidi açınca anahtarlığa geçer."
	if items.is_empty():
		panel.text(panel.body,"Çantan boş. Dükkândan aldığın eşyalar burada görünür.")
		return
	if panel.selected_item not in items: panel.selected_item = items[0]
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation",24)
	panel.body.add_child(columns)
	var grid := GridContainer.new()
	grid.name = "ItemGrid"
	grid.columns = 4
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",8)
	columns.add_child(grid)
	for identifier in items:
		var entry: Dictionary = life.catalog.entries[identifier]
		var count: int = life.economy.count(identifier)
		var slot: Button = panel.button(grid,"%s\n×%d" % [entry.name,count],func(): panel.selected_item = identifier; panel.render())
		slot.custom_minimum_size = Vector2(112,132)
		slot.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		slot.clip_text = true
		slot.tooltip_text = entry.name
		var icon_key := "material"
		if identifier.contains("bread"): icon_key = "bread"
		elif identifier.contains("water"): icon_key = "water"
		elif identifier.contains("meat"): icon_key = "meat"
		elif identifier.contains("wax") or identifier.contains("candle"): icon_key = "candle"
		elif entry.has("nutrition"): icon_key = "offering"
		slot.icon = ICONS.texture(icon_key)
		var art: Texture2D = preload("res://scripts/visual/ItemArt.gd").texture(identifier)
		if art!=null: slot.icon=art
		var custom_icon: Texture2D = life.visuals.texture_for(identifier,"icon")
		if custom_icon!=null: slot.icon = custom_icon
		slot.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		slot.add_theme_constant_override("icon_max_width",64)
		slot.expand_icon=true
		slot.set_meta("count",count)
		slot.modulate = Color("efca83") if identifier==panel.selected_item else Color.WHITE
	var detail := VBoxContainer.new()
	detail.custom_minimum_size.x = 245
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation",14)
	columns.add_child(detail)
	var selected: Dictionary = life.catalog.entries[panel.selected_item]
	var title: Label = panel.text(detail,selected.name)
	title.add_theme_font_size_override("font_size",22)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var description: Label = panel.text(detail,"Yiyecek ve içecekler ihtiyaçlarını karşılar." if selected.has("nutrition") else "Üretim, alışveriş veya ayinlerde kullanılır.")
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.text(detail,"Adet: %d" % life.economy.count(panel.selected_item))
	if selected.has("nutrition"):
		panel.button(detail,"Ye / iç",func(): panel.perform(func(): return life.needs.consume(panel.selected_item)))
	if life.game.inside_home:
		if life.visuals.texture_for(panel.selected_item)!=null:
			panel.button(detail,"Odaya yerleştir",func(): panel.perform(func(): return life.visual_props.place(panel.selected_item)))
	if life.game.inside_home and panel.context.get("storage",false):
		panel.text(detail,"Depoda: %d" % int(life.state.data.depots.get(life.home_id,{}).get(panel.selected_item,0)))
		panel.button(detail,"Sandığa koy",func(): panel.perform(func(): return life.economy.transfer(life.home_id,panel.selected_item,panel.amount.value,true)))
		panel.button(detail,"Sandıktan al",func(): panel.perform(func(): return life.economy.transfer(life.home_id,panel.selected_item,panel.amount.value,false)))
