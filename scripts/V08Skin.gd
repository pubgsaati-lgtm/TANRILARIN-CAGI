extends RefCounted
## Shared gold/charcoal fantasy UI, Astra simulation remains untouched.
const GOLD := Color("c89b50")
const GOLD_LIGHT := Color("f2d394")
const INK := Color("111317")
const CREAM := Color("f3e5c9")
const MUTED := Color("afaa9c")
const PAPER := Color("e4cfaa")
static func panel(bg: Color = Color("16191b"), edge: Color = GOLD, w: int = 2) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color=bg; s.border_color=edge; s.set_border_width_all(w); s.set_corner_radius_all(4)
	s.shadow_color=Color(0,0,0,0.65); s.shadow_size=5
	return s
static func button(b: Button) -> void:
	b.add_theme_stylebox_override("normal",panel(Color("1c2027"),Color("796343"),1))
	b.add_theme_stylebox_override("hover",panel(Color("34302b"),GOLD_LIGHT,1))
	b.add_theme_stylebox_override("pressed",panel(Color("403529"),GOLD_LIGHT,1))
	b.add_theme_stylebox_override("focus",panel(Color("20252d00"),GOLD_LIGHT,2))
	b.add_theme_stylebox_override("disabled",panel(Color("292929"),Color("5a5044"),1))
	b.add_theme_color_override("font_color",CREAM)
	b.add_theme_color_override("font_hover_color",GOLD_LIGHT)
	b.add_theme_font_size_override("font_size",14)
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND

static func tabs(control: TabContainer) -> void:
	var surface := panel(Color("11151b"),Color("796343"),1)
	surface.content_margin_left = 12
	surface.content_margin_right = 12
	surface.content_margin_top = 12
	surface.content_margin_bottom = 12
	control.add_theme_stylebox_override("panel",surface)
	for style_name in ["tab_selected","tab_unselected","tab_hovered"]:
		var selected: bool = style_name == "tab_selected"
		var style := panel(Color("30302b") if selected else Color("181c23"),GOLD if selected else Color("4d4537"),1)
		style.content_margin_left = 12
		style.content_margin_right = 12
		style.content_margin_top = 9
		style.content_margin_bottom = 9
		control.add_theme_stylebox_override(style_name,style)
	control.add_theme_font_size_override("font_size",13)
	control.add_theme_color_override("font_selected_color",GOLD_LIGHT)
	control.add_theme_color_override("font_unselected_color",MUTED)
static func edit(c: Control, parchment: bool = false) -> void:
	var bg: Color = PAPER if parchment else INK
	c.add_theme_stylebox_override("normal",panel(bg,Color("8b653f")))
	c.add_theme_stylebox_override("focus",panel(bg,GOLD_LIGHT))
	c.add_theme_color_override("font_color",Color("34241a") if parchment else CREAM)
	c.add_theme_color_override("font_placeholder_color",Color("7d6350") if parchment else MUTED)
	c.add_theme_font_size_override("font_size",16)
static func decorate_tree(root: Node) -> void:
	if root is Label: (root as Label).add_theme_color_override("font_color",CREAM)
	if root is Button: button(root as Button)
	if root is LineEdit or root is TextEdit: edit(root as Control)
	if root is ItemList:
		(root as ItemList).add_theme_stylebox_override("panel",panel(Color("17191a"),Color("6c513b"),1))
	for child in root.get_children(): decorate_tree(child)
