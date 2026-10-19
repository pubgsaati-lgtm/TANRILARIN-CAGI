extends RefCounted
## Shared dark-fantasy bronze/gold UI palette and readable control states.
const BG := Color("111317")
const PANEL := Color("16191b")
const PANEL_RAISED := Color("22201e")
const GOLD := Color("c89b50")
const HIGHLIGHT := Color("f2d394")
const RUNE := Color("7b4b30")
const CREAM := Color("f3e5c9")
const MUTED := Color("afaa9c")
const RED := Color("822d30")
const PAPER := Color("dfc69a")

static func panel(fill: Color = PANEL, border: Color = GOLD, radius: int = 4, border_size: int = 2) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(border_size)
	s.set_corner_radius_all(radius)
	s.shadow_color = Color(0,0,0,0.72)
	s.shadow_size = 7
	return s

static func style_button(b: Button, emphasized: bool = false) -> void:
	var base: Color = Color("452321") if emphasized else PANEL_RAISED
	b.add_theme_stylebox_override("normal",panel(base, GOLD, 3, 2))
	b.add_theme_stylebox_override("hover",panel(Color("553327"),HIGHLIGHT,3,2))
	b.add_theme_stylebox_override("pressed",panel(Color("352724"),HIGHLIGHT,3,2))
	b.add_theme_stylebox_override("focus",panel(Color(0,0,0,0),HIGHLIGHT,3,1))
	b.add_theme_stylebox_override("disabled",panel(Color("29292b"),Color("5d5449"),3,1))
	b.add_theme_color_override("font_color",HIGHLIGHT if emphasized else CREAM)
	b.add_theme_color_override("font_hover_color",HIGHLIGHT)
	b.add_theme_color_override("font_pressed_color",CREAM)
	b.add_theme_color_override("font_disabled_color",MUTED.darkened(0.3))
	b.add_theme_font_size_override("font_size",14)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

static func style_edit(ctrl: Control, parchment: bool = false) -> void:
	var fill: Color = Color("e4cfaa") if parchment else BG
	var edge: Color = RUNE if parchment else GOLD
	var color: Color = Color("30251b") if parchment else CREAM
	var normal: StyleBoxFlat = panel(fill,edge,2,2)
	normal.content_margin_left = 11
	normal.content_margin_right = 11
	normal.content_margin_top = 9
	normal.content_margin_bottom = 9
	ctrl.add_theme_stylebox_override("normal",normal)
	ctrl.add_theme_stylebox_override("focus",panel(fill,HIGHLIGHT,2,2))
	ctrl.add_theme_color_override("font_color",color)
	ctrl.add_theme_color_override("font_placeholder_color",color.darkened(0.3) if parchment else MUTED)
	ctrl.add_theme_color_override("caret_color",color)
	ctrl.add_theme_color_override("selection_color",Color(0.5,0.31,0.18,0.45))
	ctrl.add_theme_font_size_override("font_size",16)

static func style_tree(node: Node) -> void:
	if node is Button:
		style_button(node as Button)
	elif node is TextEdit or node is LineEdit:
		style_edit(node as Control)
	elif node is ItemList:
		var list: ItemList = node as ItemList
		list.add_theme_stylebox_override("panel",panel(Color("191818"),RUNE,3,1))
		list.add_theme_color_override("font_color",CREAM)
		list.add_theme_color_override("font_selected_color",HIGHLIGHT)
		list.add_theme_font_size_override("font_size",14)
	elif node is Label:
		var label_node: Label = node as Label
		label_node.add_theme_color_override("font_color",CREAM)
		label_node.add_theme_font_size_override("font_size",15)
	for child in node.get_children():
		style_tree(child)
