extends PanelContainer
var model: Node
var source: String = "bag"
var index: int = -1
var icon: TextureRect
var caption: Label
func initialize(value: Node, location: String, slot_index: int, label: String = "") -> void:
 model = value
 source = location
 index = slot_index
 custom_minimum_size = Vector2(72,72)
 var style: StyleBoxFlat = StyleBoxFlat.new()
 style.bg_color = Color("090e15")
 style.border_color = Color("776342")
 style.set_border_width_all(1)
 style.set_corner_radius_all(3)
 style.set_content_margin_all(4)
 add_theme_stylebox_override("panel",style)
 mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
 var box: VBoxContainer = VBoxContainer.new()
 add_child(box)
 icon = TextureRect.new()
 icon.custom_minimum_size = Vector2(60,54)
 icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
 box.add_child(icon)
 caption = Label.new()
 caption.text = label
 caption.visible = not label.is_empty()
 caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 caption.add_theme_font_size_override("font_size",11)
 box.add_child(caption)
 box.mouse_filter = Control.MOUSE_FILTER_IGNORE
 caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
 model.changed.connect(refresh)
 refresh()
func refresh() -> void:
 var id: String = model.get_item(source,index)
 var data: Dictionary = model.item_data(id)
 icon.texture = load(model.ICONS + str(data.icon)) if not data.is_empty() else null
 tooltip_text = "%s\n%s\nGüç +%d   Savunma +%d\nSürükle: taşı / kuşan" % [data.get("name","Boş yuva"),data.get("description","Eşyayı buraya bırak"),data.get("power",0),data.get("defense",0)]
func _get_drag_data(_at_position: Vector2) -> Variant:
 if model.get_item(source,index) == "": return null
 var preview: TextureRect = TextureRect.new()
 preview.texture = icon.texture
 preview.custom_minimum_size = Vector2(64,64)
 preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 set_drag_preview(preview)
 return {"inventory":model,"source":source,"index":index}
func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
 if not data is Dictionary or data.get("inventory") != model: return false
 var id: String = model.get_item(data.source,int(data.index))
 var swap_id: String = model.get_item(source,index)
 return model._accepts(source,id) and model._accepts(str(data.source),swap_id)
func _drop_data(_at_position: Vector2, data: Variant) -> void:
 model.move_item(str(data.source),int(data.index),source,index)
