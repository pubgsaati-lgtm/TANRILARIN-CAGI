extends CanvasLayer
signal time_requested
signal weather_requested(weather: String)
signal season_requested
signal panel_toggled(open: bool)
signal ability_requested(index: int)
const Slot = preload("res://VISUAL_KIT/ui/ItemSlot.gd")
const MovePanel = preload("res://VISUAL_KIT/ui/MovablePanel.gd")
const GOLD := Color("b89a5c")
const PALE := Color("e1d5b6")
var root: Control
var inventory: Node
var panels: Dictionary = {}
var hp_orb: ShaderMaterial
var mp_orb: ShaderMaterial
var hp_label: Label
var mp_label: Label
var region_label: Label
var status_label: Label
var environment_label: Label
var context_label: Label
var stat_label: Label
var cooldowns: Array[float] = [0.0,0.0,0.0,0.0]
var ability_buttons: Array[Button] = []
var weather_options: OptionButton
func _ready() -> void:
 layer = 10
 root = Control.new()
 root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 root.mouse_filter = Control.MOUSE_FILTER_IGNORE
 add_child(root)
 var theme: Theme = Theme.new()
 theme.default_font_size = 15
 theme.set_color("font_color","Label",PALE)
 theme.set_color("font_color","Button",PALE)
 theme.set_color("font_hover_color","Button",Color.WHITE)
 theme.set_stylebox("normal","Button",_style(Color("15191deb"),GOLD,1,5))
 theme.set_stylebox("hover","Button",_style(Color("343027"),Color("f4d58c"),2,5))
 theme.set_stylebox("pressed","Button",_style(Color("49402a"),GOLD,1,5))
 theme.set_stylebox("panel","PanelContainer",_style(Color("10151bf5"),GOLD,1,8))
 root.theme = theme
 _build_identity()
 _build_environment()
 _build_actionbar()
 _build_navigation()
 context_label = _label("",15)
 context_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
 context_label.position = Vector2(-260,-166)
 context_label.size = Vector2(520,24)
 context_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 context_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
 root.add_child(context_label)
func _style(bg: Color, border: Color, width: int, radius: int) -> StyleBoxFlat:
 var style: StyleBoxFlat = StyleBoxFlat.new()
 style.bg_color = bg
 style.border_color = border
 style.set_border_width_all(width)
 style.set_corner_radius_all(radius)
 style.content_margin_left = 12
 style.content_margin_right = 12
 style.content_margin_top = 8
 style.content_margin_bottom = 8
 style.shadow_color = Color(0,0,0,0.5)
 style.shadow_size = 9
 return style
func _label(text: String, font_size: int = 15) -> Label:
 var label: Label = Label.new()
 label.text = text
 label.add_theme_font_size_override("font_size",font_size)
 return label
func _button(text: String, callback: Callable) -> Button:
 var button: Button = Button.new()
 button.text = text
 button.pressed.connect(callback)
 button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
 return button
func _build_identity() -> void:
 var panel: PanelContainer = PanelContainer.new()
 panel.position = Vector2(28,24)
 panel.size = Vector2(260,80)
 root.add_child(panel)
 var row: HBoxContainer = HBoxContainer.new()
 panel.add_child(row)
 var portrait: TextureRect = TextureRect.new()
 portrait.texture = preload("res://VISUAL_KIT/ui/icons/portrait.png")
 portrait.custom_minimum_size = Vector2(58,58)
 portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 row.add_child(portrait)
 var titles: VBoxContainer = VBoxContainer.new()
 row.add_child(titles)
 titles.add_child(_label("KÜL YOLCUSU",19))
 region_label = _label("I. SEVİYE  ·  KARAKANDİL",11)
 titles.add_child(region_label)
 var xp: ProgressBar = ProgressBar.new()
 xp.custom_minimum_size = Vector2(170,5)
 xp.show_percentage = false
 xp.value = 36
 titles.add_child(xp)
 status_label = _label("",12)
 status_label.position = Vector2(40,112)
 status_label.add_theme_color_override("font_color",Color("c6d7d1"))
 root.add_child(status_label)
 status_label.hide()
func _build_environment() -> void:
 var panel: PanelContainer = PanelContainer.new()
 panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
 panel.position = Vector2(-342,24)
 panel.size = Vector2(314,94)
 root.add_child(panel)
 var box: VBoxContainer = VBoxContainer.new()
 panel.add_child(box)
 environment_label = _label("Gündüz  ·  Açık  ·  İlkbahar",14)
 box.add_child(environment_label)
 var row: HBoxContainer = HBoxContainer.new()
 box.add_child(row)
 row.add_child(_button("◷ Vakit",func() -> void: time_requested.emit()))
 weather_options = OptionButton.new()
 for entry: String in ["Açık","Yağmur","Kar","Sis","Fırtına"]: weather_options.add_item(entry)
 weather_options.item_selected.connect(func(index: int) -> void: weather_requested.emit(["clear","rain","snow","fog","storm"][index]))
 row.add_child(weather_options)
 row.add_child(_button("❖ Mevsim",func() -> void: season_requested.emit()))
func _build_actionbar() -> void:
 var bar: HBoxContainer = HBoxContainer.new()
 bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
 bar.position = Vector2(-300,-132)
 bar.add_theme_constant_override("separation",12)
 root.add_child(bar)
 var hp_box: VBoxContainer = _make_orb(Color("b12337"))
 bar.add_child(hp_box)
 hp_orb = hp_box.get_meta("material")
 hp_label = hp_box.get_meta("label")
 var middle: VBoxContainer = VBoxContainer.new()
 bar.add_child(middle)
 var ornament: Label = _label("──────  ◆  YEMİNİN MÜHRÜ  ◆  ──────",12)
 ornament.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 middle.add_child(ornament)
 var abilities: HBoxContainer = HBoxContainer.new()
 abilities.add_theme_constant_override("separation",7)
 middle.add_child(abilities)
 var names: Array[String] = ["Saldırı","Etkileşim","Düşüş","Diriliş"]
 var icons: Array[String] = ["sword","axe","armor","cape"]
 for i: int in range(4):
  var button: Button = _button("%d  %s" % [i+1,names[i]],_activate_ability.bind(i))
  button.icon = load("res://VISUAL_KIT/ui/icons/%s.png" % icons[i])
  button.expand_icon = true
  button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
  button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
  button.custom_minimum_size = Vector2(78,74)
  button.add_theme_constant_override("icon_max_width",36)
  button.add_theme_font_size_override("font_size",11)
  abilities.add_child(button)
  ability_buttons.append(button)
 var mp_box: VBoxContainer = _make_orb(Color("246eae"))
 bar.add_child(mp_box)
 mp_orb = mp_box.get_meta("material")
 mp_label = mp_box.get_meta("label")
 set_vitals(100,100,80,80)
func _make_orb(color: Color) -> VBoxContainer:
 var box: VBoxContainer = VBoxContainer.new()
 var frame: PanelContainer = PanelContainer.new()
 frame.add_theme_stylebox_override("panel",_style(Color("11151b"),GOLD,3,50))
 frame.custom_minimum_size = Vector2(96,96)
 box.add_child(frame)
 var orb: ColorRect = ColorRect.new()
 orb.custom_minimum_size = Vector2(72,72)
 orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
 var material: ShaderMaterial = ShaderMaterial.new()
 material.shader = preload("res://VISUAL_KIT/ui/orb.gdshader")
 material.set_shader_parameter("liquid_color",color)
 material.set_shader_parameter("fill_level",1.0)
 orb.material = material
 frame.add_child(orb)
 var filigree: Control = preload("res://VISUAL_KIT/ui/OrbFiligree.gd").new()
 filigree.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 orb.add_child(filigree)
 var label: Label = _label("",12)
 label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 box.add_child(label)
 box.set_meta("material",material)
 box.set_meta("label",label)
 return box
func _build_navigation() -> void:
 var row: HBoxContainer = HBoxContainer.new()
 row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
 row.name = "Navigation"
 row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
 row.grow_vertical = Control.GROW_DIRECTION_BEGIN
 row.offset_left = -24
 row.offset_right = -24
 row.offset_top = -20
 row.offset_bottom = -20
 row.add_theme_constant_override("separation",6)
 root.add_child(row)
 for data: Array in [["inventory","I · Çanta"],["character","C · Yolcu"],["quest","J · Görev"],["map","M · Harita"]]:
  row.add_child(_button(str(data[1]),toggle_panel.bind(str(data[0]))))
func setup(model: Node) -> void:
 if not is_node_ready(): await ready
 inventory = model
 _build_inventory()
 _build_character()
 _build_quest()
 _build_map()
 inventory.changed.connect(_refresh_stats)
 _refresh_stats()
func _panel(key: String, title: String, panel_size: Vector2) -> VBoxContainer:
 var panel: PanelContainer = MovePanel.new()
 panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
 panel.position = Vector2(-panel_size.x-28,148)
 panel.custom_minimum_size = panel_size
 root.add_child(panel)
 panels[key] = panel
 var box: VBoxContainer = VBoxContainer.new()
 box.add_theme_constant_override("separation",12)
 panel.add_child(box)
 var header: HBoxContainer = HBoxContainer.new()
 header.mouse_filter = Control.MOUSE_FILTER_IGNORE
 box.add_child(header)
 var label: Label = _label(title,22)
 label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 label.mouse_filter = Control.MOUSE_FILTER_IGNORE
 header.add_child(label)
 header.add_child(_button("×",toggle_panel.bind(key)))
 box.add_child(HSeparator.new())
 panel.hide()
 return box
func _build_inventory() -> void:
 var box: VBoxContainer = _panel("inventory","◆  YOLCUNUN HEYBESİ",Vector2(382,495))
 var equipment_row: HBoxContainer = HBoxContainer.new()
 equipment_row.add_theme_constant_override("separation",20)
 equipment_row.alignment = BoxContainer.ALIGNMENT_CENTER
 box.add_child(equipment_row)
 for slot_data: Array in [["armor","ZIRH"],["cape","PELERİN"],["weapon","SİLAH"]]:
  var slot: PanelContainer = Slot.new()
  slot.initialize(inventory,str(slot_data[0]),-1,str(slot_data[1]))
  equipment_row.add_child(slot)
 box.add_child(_label("EŞYALAR    /    16 YUVA",12))
 var grid: GridContainer = GridContainer.new()
 grid.columns = 4
 grid.add_theme_constant_override("h_separation",8)
 grid.add_theme_constant_override("v_separation",8)
 box.add_child(grid)
 for i: int in range(inventory.items.size()):
  var slot: PanelContainer = Slot.new()
  slot.initialize(inventory,"bag",i)
  grid.add_child(slot)
 box.add_child(_label("Sürükle ve bırak: taşı, kuşan veya çıkar.\nAyrıntılar için eşyanın üzerinde bekle.",12))
func _build_character() -> void:
 var box: VBoxContainer = _panel("character","◆  KÜL YOLCUSU",Vector2(340,300))
 box.add_child(_label("İNSAN  /  YEMİNLİ GEZGİN",12))
 stat_label = _label("",18)
 box.add_child(stat_label)
 box.add_child(_label("Kuşandığın eşya gücünü ve savunmanı\ndeğiştirir. Çantanı I ile aç.",14))
func _refresh_stats() -> void:
 if not is_instance_valid(stat_label) or inventory == null: return
 var values: Dictionary = inventory.stats()
 stat_label.text = "SEVİYE          1\n\nSALDIRI         %d\nSAVUNMA      %d\n\nDENEYİM       36 / 100" % [int(values.power),int(values.defense)]
func _build_quest() -> void:
 var box: VBoxContainer = _panel("quest","◆  YOL DEFTERİ",Vector2(350,330))
 box.add_child(_label("KÜLLERİN ARDINDA",18))
 box.add_child(_label("Vadinin eski yollarını keşfet.\n\n◇  Köy meydanına ulaş\n◇  Demir göğüslüğünü kuşan\n◇  Gümüş kılıcını hazırla",15))
 box.add_child(_label("W A S D  ·  Yürü\nFare  ·  Bakış / kamera\nI  ·  Çanta     C  ·  Karakter\nJ  ·  Görev     M  ·  Harita\n1–4  ·  Yetenekler",13))
func _build_map() -> void:
 var box: VBoxContainer = _panel("map","◆  KARAKANDİL",Vector2(390,380))
 var map: Control = Control.new()
 map.custom_minimum_size = Vector2(360,270)
 var center: Vector2 = Vector2(180,84)
 var positions: Array[Vector2] = [Vector2(-590,-70),Vector2(0,-290),Vector2(590,-40),Vector2(-690,480),Vector2(0,690),Vector2(690,470)]
 var names: Array[String] = ["Han","Şapel","Dergâh","Ev","Tüccar","Demirci"]
 map.draw.connect(func() -> void:
  map.draw_rect(Rect2(0,0,360,270),Color("172221"))
  map.draw_rect(Rect2(1,1,358,268),Color("5d583e"),false,1)
  var fountain: Vector2 = center+Vector2(0,40)*0.17
  for point: Vector2 in positions:
   map.draw_line(fountain,center+point*0.17,Color("75684d"),8,true)
  map.draw_circle(fountain,18,Color("93805a"))
  map.draw_circle(fountain,7,Color("6fa0a3"))
  for point: Vector2 in positions:
   var pos: Vector2 = center+point*0.17
   map.draw_rect(Rect2(pos-Vector2(16,11),Vector2(32,22)),Color("47483a"))
   map.draw_rect(Rect2(pos-Vector2(16,11),Vector2(32,22)),GOLD,false,1)
  map.draw_circle(fountain+Vector2(0,20),4,Color("eed58e"))
 )
 box.add_child(map)
 for i: int in range(positions.size()):
  var label: Label = _label(names[i],12)
  label.position = center+positions[i]*0.17+Vector2(-30,14)
  label.size = Vector2(60,18)
  label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
  map.add_child(label)
 var north: Label = _label("K ↑",13)
 north.position = Vector2(324,10)
 map.add_child(north)
 box.add_child(_label("◆  Köy meydanı       Mavi: çeşme",12))
func toggle_panel(key: String) -> void:
 if not panels.has(key): return
 var panel: Control = panels[key]
 var should_open: bool = not panel.visible
 for value: Control in panels.values(): value.hide()
 panel.visible = should_open
 panel_toggled.emit(should_open)
func set_vitals(hp: float, maxhp: float, mp: float, maxmp: float) -> void:
 if hp_orb == null: return
 var tween: Tween = create_tween().set_parallel(true)
 tween.tween_method(func(value: float) -> void: hp_orb.set_shader_parameter("fill_level",value),float(hp_orb.get_shader_parameter("fill_level")),clampf(hp/maxf(maxhp,1.0),0,1),0.4)
 tween.tween_method(func(value: float) -> void: mp_orb.set_shader_parameter("fill_level",value),float(mp_orb.get_shader_parameter("fill_level")),clampf(mp/maxf(maxmp,1.0),0,1),0.4)
 hp_label.text = "%d / %d" % [hp,maxhp]
 mp_label.text = "%d / %d" % [mp,maxmp]
func set_environment(time_name: String, weather: String, season: String) -> void:
 if environment_label: environment_label.text = "%s  ·  %s  ·  %s" % [time_name,weather,season]
 var weather_index: Dictionary = {"clear":0,"Açık":0,"rain":1,"Yağmur":1,"snow":2,"Kar":2,"fog":3,"Sis":3,"storm":4,"Fırtına":4}
 if weather_options and weather_index.has(weather): weather_options.select(int(weather_index[weather]))
func set_region(title: String) -> void:
 if region_label: region_label.text = "I. SEVİYE  ·  " + title
func set_status(text: String) -> void:
 if status_label:
  status_label.text = "◆  " + text if not text.is_empty() else ""
  status_label.visible = not text.is_empty()
func set_context(text: String) -> void:
 if context_label: context_label.text = text
func _activate_ability(index: int) -> void:
 if cooldowns[index] > 0: return
 cooldowns[index] = [1.2,4.0,6.0,8.0][index]
 ability_requested.emit(index)
func _process(delta: float) -> void:
 var names: Array[String] = ["Saldırı","Etkileşim","Düşüş","Diriliş"]
 for i: int in range(ability_buttons.size()):
  cooldowns[i] = maxf(0,cooldowns[i]-delta)
  ability_buttons[i].text = "%.1f sn" % cooldowns[i] if cooldowns[i] > 0 else "%d  %s" % [i+1,names[i]]
  ability_buttons[i].modulate = Color(0.55,0.55,0.6) if cooldowns[i] > 0 else Color.WHITE
func _unhandled_key_input(event: InputEvent) -> void:
 if not event is InputEventKey or not event.pressed or event.echo: return
 var keys: Dictionary = {KEY_I:"inventory",KEY_C:"character",KEY_J:"quest",KEY_M:"map"}
 if keys.has(event.keycode):
  toggle_panel(str(keys[event.keycode]))
  get_viewport().set_input_as_handled()
 elif event.keycode >= KEY_1 and event.keycode <= KEY_4:
  _activate_ability(event.keycode-KEY_1)
  get_viewport().set_input_as_handled()
 elif event.keycode == KEY_ESCAPE:
  for panel: Control in panels.values(): panel.hide()
  panel_toggled.emit(false)
