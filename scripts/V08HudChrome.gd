extends Control

signal action_requested(action: String)
const SKIN = preload("res://scripts/V08Skin.gd")
const ICONS = preload("res://scripts/HudIcons.gd")
const CHARACTER = preload("res://scripts/CharacterVisual.gd")
const GOLD := Color("c89b50")
const LIGHT := Color("f2d394")
const MUTED := Color("aaa79d")
var state: Dictionary = {}
var citizen: Dictionary = {}
var actions: Dictionary = {}
var clock_label: Label
var weather_label: Label
var resources: Array[Label] = []
var founder_portrait: TextureRect
var founder_atlas := AtlasTexture.new()
var founder_rank: Label
var founder_name: Label
var health: ProgressBar
var fatigue: ProgressBar
var health_text: Label
var fatigue_text: Label
var warning: Label
var founder_detail: Label
var citizen_card: Panel
var citizen_name: Label
var citizen_detail: Label
var citizen_portrait: TextureRect
var portrait_atlas := AtlasTexture.new()
var minimap: Panel
var player_pos := Vector2.ZERO
var npcs: Array = []
var zoom: float = 1.0
var citizen_stats: Array[ProgressBar] = []
var citizen_values: Array[Label] = []
var objective_kind: Label
var objective_title: Label
var objective_detail: Label
var objective_button: Button
var toast_label: Label
var region_label: Label
var minimap_title: Label

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1280,720)
	var top := card("TopBar",Rect2(12,10,1256,54))
	text(top,"TANRILARIN ÇAĞI",Rect2(18,7,250,25),19,LIGHT)
	region_label = text(top,"K A R A K U Y U",Rect2(19,33,225,16),10,MUTED)
	clock_label = text(top,"",Rect2(280,7,310,22),15,LIGHT)
	weather_label = text(top,"",Rect2(280,31,310,18),11,MUTED)
	for index in range(4):
		var column := 623+index*133
		text(top,["ALTIN","ODUN","TAŞ","MÜRİT"][index],Rect2(column,7,125,17),10,MUTED)
		resources.append(text(top,"0",Rect2(column,24,125,25),18,LIGHT))
	var settings := action(top,"settings","",Rect2(1196,7,46,40),"settings")
	settings.tooltip_text = "Yönetim · mürit görevlendirme, kayıt ve oyun hızı"
	var founder := card("FounderCard",Rect2(16,576,268,128))
	founder_portrait = TextureRect.new()
	founder_portrait.texture = founder_atlas
	founder_portrait.position = Vector2(13,10)
	founder_portrait.size = Vector2(48,48)
	founder_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	founder_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	founder_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	founder_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	founder.add_child(founder_portrait)
	founder_name = text(founder,"",Rect2(71,6,180,22),15,LIGHT)
	founder_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	founder_rank = text(founder,"",Rect2(71,27,180,17),12,GOLD)
	founder_detail = text(founder,"",Rect2(71,45,180,16),10,MUTED)
	health_text = text(founder,"Sağlık",Rect2(14,65,88,18),11)
	fatigue_text = text(founder,"Yorgunluk",Rect2(14,87,88,18),11)
	health = meter(founder,Rect2(105,69,147,7),Color("a25555"))
	fatigue = meter(founder,Rect2(105,91,147,7),GOLD)
	warning = text(founder,"",Rect2(14,107,240,16),10,LIGHT)
	var hotbar := card("ActionBar",Rect2(302,630,672,74))
	var specs := [["book","B · KİTAP"],["cult","T · TARİKAT"],["spell","R · BÜYÜ"],["home","H · EV"],["sermon","V · VAAZ"],["attack","Q · SALDIR"],["talk","E · KONUŞ"]]
	for index in range(specs.size()):
		var spec: Array = specs[index]
		var button := action(hotbar,spec[0],spec[1],Rect2(9+index*93,8,86,58),spec[0])
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.add_theme_constant_override("icon_max_width",23)
		button.add_theme_font_size_override("font_size",10)
	text(self,"WASD  HAREKET     G  BLOK     X  YATIŞTIR",Rect2(340,605,600,17),10,MUTED)
	var navigation := card("Navigation",Rect2(992,630,272,74))
	action(navigation,"society","J · TOPLULUK",Rect2(8,8,126,58),"cult").add_theme_font_size_override("font_size",11)
	action(navigation,"catalog","KATALOG / AYİN",Rect2(140,8,124,58),"ritual").add_theme_font_size_override("font_size",10)
	for key in ["society","catalog"]:
		actions[key].icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		actions[key].vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		actions[key].add_theme_constant_override("icon_max_width",23)
	var objective := card("ObjectiveCard",Rect2(976,82,288,198))
	objective_kind = text(objective,"ANA GÖREV",Rect2(16,13,256,18),10,GOLD)
	objective_title = text(objective,"",Rect2(16,37,256,44),16,LIGHT,true)
	objective_detail = text(objective,"",Rect2(16,85,256,65),12,SKIN.CREAM,true)
	objective_button = action(objective,"objective","J · GÜNLÜĞÜ AÇ",Rect2(16,158,256,28),"book")
	objective_button.add_theme_font_size_override("font_size",11)
	objective_button.add_theme_constant_override("icon_max_width",16)
	citizen_card = card("CitizenCard",Rect2(976,294,288,263))
	text(citizen_card,"SEÇİLİ KİŞİ",Rect2(16,12,256,18),10,GOLD)
	citizen_portrait = TextureRect.new()
	citizen_portrait.position = Vector2(16,32)
	citizen_portrait.size = Vector2(30,30)
	citizen_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	citizen_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	citizen_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	citizen_card.add_child(citizen_portrait)
	citizen_name = text(citizen_card,"",Rect2(54,36,218,23),18,LIGHT)
	citizen_detail = text(citizen_card,"",Rect2(16,65,256,45),12,MUTED,true)
	for index in range(6):
		text(citizen_card,["Sağlık","Güven","Şüphe","Korku","İlgi","Sadakat"][index],Rect2(16,118+index*21,88,18),11)
		citizen_stats.append(meter(citizen_card,Rect2(107,124+index*21,122,6),GOLD if index > 0 else Color("a25555")))
		citizen_values.append(text(citizen_card,"",Rect2(237,118+index*21,35,18),11,LIGHT))
	citizen_card.visible = false
	minimap = card("Minimap",Rect2(16,82,268,184))
	minimap.draw.connect(_draw_minimap)
	minimap_title = text(minimap,"KARAKUYU",Rect2(14,12,145,20),12,LIGHT)
	action(minimap,"zoom_in","+",Rect2(189,9,30,25),"prophecy").tooltip_text = "Haritayı yakınlaştır"
	action(minimap,"zoom_out","−",Rect2(225,9,30,25),"prophecy").tooltip_text = "Haritayı uzaklaştır"
	for key in ["zoom_in","zoom_out"]:
		actions[key].icon = null
		actions[key].set_deferred("size",Vector2(30,25))
	minimap.visible = false
	toast_label = text(self,"",Rect2(346,530,584,62),13,LIGHT,true)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var notification_style := SKIN.panel(Color("15171ded"),Color("795e38"),1)
	notification_style.content_margin_left = 16
	notification_style.content_margin_right = 16
	notification_style.content_margin_top = 8
	notification_style.content_margin_bottom = 8
	toast_label.add_theme_stylebox_override("normal",notification_style)
	toast_label.visible = false
	compact_layout()

func compact_layout() -> void:
	get_node("FounderCard").position = Vector2(16,530)
	get_node("Navigation").hide()
	var hotbar := get_node("ActionBar")
	hotbar.position = Vector2(570,657)
	hotbar.size = Vector2(256,50)
	for control in hotbar.get_children(): control.hide()
	actions.book.show()
	actions.book.position = Vector2(132,8)
	actions.book.size = Vector2(114,36)
	actions.book.text = "B · Kitap"
	actions.book.add_theme_constant_override("icon_max_width",18)
	actions.book.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	actions.book.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	actions.society.reparent(hotbar)
	actions.society.position = Vector2(8,8)
	actions.society.size = Vector2(114,36)
	actions.society.text = "J · Topluluk"
	actions.society.add_theme_constant_override("icon_max_width",18)
	actions.society.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	actions.society.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	actions.society.show()
	for child in get_children():
		if child is Label and child.text.begins_with("WASD"): child.hide()
	var objective := get_node("ObjectiveCard")
	objective.position = Vector2(16,80)
	objective.size = Vector2(290,58)
	objective_kind.hide()
	objective_detail.hide()
	objective_title.position = Vector2(12,8)
	objective_title.size = Vector2(265,40)
	objective_title.add_theme_font_size_override("font_size",13)
	objective_button.position = Vector2(0,0)
	objective_button.size = Vector2(290,58)
	objective_button.modulate = Color(1,1,1,0)
	citizen_card.position = Vector2(980,80)
	citizen_card.size = Vector2(284,108)
	for control in citizen_stats: control.hide()
	for control in citizen_values: control.hide()
	for child in citizen_card.get_children():
		if child is Label and child.position.y>=118: child.hide()

func card(node_name: String, area: Rect2) -> Panel:
	var panel := Panel.new()
	panel.name = node_name
	panel.position = area.position
	panel.size = area.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel",SKIN.panel(Color("11151bf5"),Color("8b7044"),1))
	panel.draw.connect(_draw_trim.bind(panel))
	add_child(panel)
	return panel

func text(parent: Node, message: String, area: Rect2, font_size: int = 12, color: Color = SKIN.CREAM, wrap: bool = false) -> Label:
	var label := Label.new()
	label.text = message
	label.position = area.position
	label.size = area.size
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	if wrap: label.max_lines_visible = maxi(1,int(area.size.y/(font_size*1.35)))
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func meter(parent: Node, area: Rect2, color: Color) -> ProgressBar:
	var progress := ProgressBar.new()
	progress.position = area.position
	progress.show_percentage = false
	progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for style_name in ["background","fill"]:
		var style := StyleBoxFlat.new()
		style.bg_color = color if style_name == "fill" else Color("25282e")
		style.set_corner_radius_all(2)
		progress.add_theme_stylebox_override(style_name,style)
	parent.add_child(progress)
	progress.set_deferred("size",area.size)
	return progress

func action(parent: Node, key: String, caption: String, area: Rect2, icon_key: String) -> Button:
	var button := Button.new()
	button.text = caption
	button.position = area.position
	button.size = area.size
	button.icon = ICONS.texture(icon_key)
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width",24)
	button.focus_mode = Control.FOCUS_NONE
	SKIN.button(button)
	button.pressed.connect(func(): action_requested.emit(key))
	parent.add_child(button)
	actions[key] = button
	return button

func update_view(info: Dictionary, selected: Dictionary, position: Vector2, people: Array) -> void:
	state = info.duplicate()
	region_label.text = str(state.get("region","Karakuyu")).to_upper()
	minimap_title.text = region_label.text
	citizen = selected.duplicate()
	player_pos = position
	npcs = people.duplicate()
	minimap.queue_redraw()
	clock_label.text = "%d. GÜN  ·  %02d:%02d  ·  %s" % [state.get("day",1),state.get("hour",8),state.get("minute",0),state.get("season","")]
	weather_label.text = "%s · %s · Yağmur %d%%" % [state.get("temperature",""),state.get("weather",""),state.get("rain",0)]
	for index in range(resources.size()):
		resources[index].text = str(state.get(["coins","wood","stone","followers"][index],0))
	founder_name.text = str(state.get("player_name","İsimsiz"))
	founder_name.tooltip_text = founder_name.text
	founder_rank.text = str(state.get("player_rank","Köylü"))
	var face: Texture2D = state.get("player_texture",CHARACTER.texture(CHARACTER.PLAYER_PROFILE,0))
	if face!=null and founder_atlas.atlas!=face:
		founder_atlas.atlas = face
		var bounds: Rect2i = face.get_image().get_region(Rect2i(0,0,64,64)).get_used_rect()
		founder_atlas.region = Rect2(bounds.position,Vector2(bounds.size.x,maxi(1,roundi(bounds.size.y*0.5))))
	founder_detail.text = "%d yaş · Mana %d" % [state.get("age",26),state.get("mana",0)]
	health.value = state.get("hp",100)
	fatigue.value = 100-clampf(float(state.get("stamina",100)),0,100)
	health_text.text = "Sağlık  %d" % health.value
	fatigue_text.text = "Yorgunluk  %d" % fatigue.value
	warning.text = "AĞIR YARALI · Dikkatli ol" if health.value <= 35 else ("YORGUN · Dinlenmen gerek" if fatigue.value >= 75 else "Saygınlık %d · Ün %d" % [state.get("respect",0),state.get("fame",0)])
	warning.add_theme_color_override("font_color",Color("ef9d88") if health.value <= 35 or fatigue.value >= 75 else MUTED)
	get_node("FounderCard").visible = true
	var objective: Dictionary = state.get("objective",{})
	objective_kind.text = str(objective.get("kind","ANA GÖREV"))
	objective_title.text = str(objective.get("title",state.get("quest","")))
	objective_detail.text = str(objective.get("detail",state.get("quest_desc","")))
	objective_button.tooltip_text = objective_detail.text
	objective_button.text = "AYİNİ İNCELE  →" if objective.get("ritual",false) else "J · GÜNLÜĞÜ AÇ"
	citizen_card.visible = not citizen.is_empty()
	if citizen_card.visible:
		var portrait_texture: Texture2D = state.get("citizen_texture")
		if portrait_texture != null and portrait_atlas.atlas != portrait_texture:
			portrait_atlas.atlas = portrait_texture
			portrait_atlas.region = Rect2(0,0,portrait_texture.get_width()/4.0,portrait_texture.get_height()/4.0)
			citizen_portrait.texture = portrait_atlas
		citizen_name.text = str(citizen.get("name","Köylü"))
		citizen_detail.text = "%s · %d yaş\n%s · %s" % [citizen.get("job",""),citizen.get("age",0),citizen.get("trait",""),"ÖLDÜ" if citizen.get("dead",false) else ("Mürit" if citizen.get("follower",false) else "Bağımsız")]
		for index in range(citizen_stats.size()):
			var value := int(citizen.get(["hp","trust","doubt","fear","interest","loyalty"][index],0))
			citizen_stats[index].value = value
			citizen_values[index].text = str(value)
	queue_redraw()

func change_map_zoom(amount: float) -> void:
	zoom = clampf(zoom+amount,1.0,2.4)
	minimap.queue_redraw()

func _draw_minimap() -> void:
	var area := Rect2(14,43,240,122)
	minimap.draw_rect(area,Color("242d2b"))
	var center: Vector2 = player_pos if zoom > 1.01 else Vector2(1248,832)
	var origin: Vector2 = center-Vector2(1248,832)/zoom
	var factor: Vector2 = area.size/Vector2(2496,1664)*zoom
	for person in npcs:
		var point: Vector2 = area.position+((person as Vector2)-origin)*factor
		if area.has_point(point): minimap.draw_circle(point,2.5,GOLD)
	var here: Vector2 = area.position+(player_pos-origin)*factor
	if area.has_point(here): minimap.draw_circle(here,4,LIGHT)

func _draw_trim(panel: Panel) -> void:
	for corner in [Vector2.ZERO,Vector2(panel.size.x,0),Vector2(0,panel.size.y),panel.size]:
		var direction := Vector2(1 if corner.x == 0 else -1,1 if corner.y == 0 else -1)
		panel.draw_line(corner+direction*Vector2(4,12),corner+direction*Vector2(4,4),LIGHT,1)
		panel.draw_line(corner+direction*Vector2(4,4),corner+direction*Vector2(12,4),LIGHT,1)
