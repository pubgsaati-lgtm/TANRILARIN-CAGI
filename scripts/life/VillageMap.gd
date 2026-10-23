extends Control
## Full village overview, projected directly from live world and service coordinates.
const SKIN = preload("res://scripts/V08Skin.gd")
const MAP_AREA := Rect2(35,110,900,555)
var game
var heading: Label
var legend: VBoxContainer
var entries: Array[Dictionary] = []
var selected_id := ""

func _init() -> void:
	visible = false
	z_index = 150

func setup(owner_game) -> void:
	game = owner_game
	size = Vector2(1280,720)
	mouse_filter = Control.MOUSE_FILTER_STOP
	heading = Label.new()
	heading.position = Vector2(35,24)
	heading.add_theme_font_size_override("font_size",28)
	heading.add_theme_color_override("font_color",SKIN.GOLD_LIGHT)
	add_child(heading)
	var close := Button.new()
	close.text = "KAPAT · M / ESC"
	close.position = Vector2(1030,25)
	close.size = Vector2(215,40)
	close.focus_mode = Control.FOCUS_NONE
	SKIN.button(close)
	close.pressed.connect(hide)
	add_child(close)
	var hint := Label.new()
	hint.text = "KÖYÜN TAMAMI · Noktaları sağdaki listeden seç · Mavi işaret: sen"
	hint.position = Vector2(35,72)
	hint.add_theme_font_size_override("font_size",17)
	hint.add_theme_color_override("font_color",SKIN.CREAM)
	add_child(hint)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(960,110)
	scroll.size = Vector2(285,555)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	legend = VBoxContainer.new()
	legend.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	legend.add_theme_constant_override("separation",7)
	scroll.add_child(legend)

func toggle() -> void:
	if visible: hide()
	else: show_map()

func points() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var seen: Dictionary = {}
	var region := str(game.life.state.data.region_id)
	for identifier in game.life.visits.doors:
		var door: Dictionary = game.life.visits.doors[identifier]
		if door.get("region",region)!=region or door.get("kind","") not in ["shop","venue"]: continue
		found.append({"id":str(identifier),"name":str(door.get("name","Mekân")),"position":game.life.visits.door_point(door),"kind":str(door.get("shop_type",door.get("venue","shop")))})
		seen[str(door.get("shop_id",identifier))] = true
	for identifier in game.life.catalog.entries:
		var item: Dictionary = game.life.catalog.entries[identifier]
		if item.get("kind","")!="shop" or item.get("region","")!=region or seen.has(identifier): continue
		found.append({"id":str(identifier),"name":str(item.name),"position":Vector2(float(item.x),float(item.y)),"kind":"shop"})
	for identifier in game.life.state.data.properties:
		var property: Dictionary = game.life.state.data.properties[identifier]
		if property.get("region","")!=region or -1 not in property.get("owners",[]) or not property.get("built",false): continue
		found.append({"id":str(identifier),"name":"Evim · "+str(property.get("name","Ev")),"position":Vector2(float(property.get("x",0)),float(property.get("y",0))),"kind":"home"})
	for kind in ["cemetery","meeting","worship","water"]:
		if not game.life.zones.entries(region).has(kind): continue
		found.append({"id":"zone."+kind,"name":str(game.life.zones.NAMES[kind]),"position":game.life.zones.center(region,kind),"kind":kind})
	return found

func show_map() -> void:
	entries = points()
	selected_id = ""
	heading.text = str(game.life.state.data.region_id).to_upper()+" · KÖY HARİTASI"
	for child in legend.get_children():
		legend.remove_child(child)
		child.queue_free()
	for index in entries.size():
		var entry: Dictionary = entries[index]
		var button := Button.new()
		button.text = "%02d  %s" % [index+1,entry.name]
		button.custom_minimum_size = Vector2(265,38)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.tooltip_text = entry.name
		button.focus_mode = Control.FOCUS_NONE
		SKIN.button(button)
		button.pressed.connect(func(): selected_id = entry.id; queue_redraw())
		legend.add_child(button)
		if game.life.workplace_staff.data().shops.has(str(entry.id)):
			var card := Label.new()
			card.custom_minimum_size.x = 265
			card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			card.add_theme_font_size_override("font_size",15)
			card.text = game.life.workplace_staff.describe(str(entry.id))
			card.hide()
			legend.add_child(card)
			button.pressed.connect(func(): card.visible = not card.visible)
	show()
	queue_redraw()

func map_rect() -> Rect2:
	var extent: Vector2 = game.world.world_size
	var scale_factor := minf(MAP_AREA.size.x/extent.x,MAP_AREA.size.y/extent.y)
	var dimensions := extent*scale_factor
	return Rect2(MAP_AREA.get_center()-dimensions/2,dimensions)

func world_to_map(point: Vector2) -> Vector2:
	var area := map_rect()
	return area.position+point/game.world.world_size*area.size

func _input(event: InputEvent) -> void:
	if not visible: return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_M,KEY_ESCAPE]:
		hide()
		get_viewport().set_input_as_handled()

func _draw() -> void:
	if game == null: return
	draw_rect(Rect2(Vector2.ZERO,size),Color("10151a"))
	draw_line(Vector2(35,96),Vector2(1245,96),SKIN.GOLD_LIGHT,1)
	var area := map_rect()
	draw_rect(area,Color("46523a"))
	# Read the same polygons used by MainGround: no decorative or invented map.
	if is_instance_valid(game.world.painterly_ground):
		for child in game.world.painterly_ground.get_children():
			if not child is Polygon2D: continue
			var polygon := PackedVector2Array()
			for vertex in child.polygon: polygon.append(world_to_map(vertex))
			var path: String = child.texture.resource_path if child.texture != null else ""
			var tint := Color("46523a")
			if path.contains("stone"): tint = Color("858577")
			elif path.contains("mud"): tint = Color("a18c68")
			draw_colored_polygon(polygon,tint)
	var region := str(game.life.state.data.region_id)
	for kind in ["water","cemetery"]:
		var bounds: Rect2 = game.life.zones.bounds(region,kind)
		if bounds.size == Vector2.ZERO: continue
		var projected := Rect2(world_to_map(bounds.position),world_to_map(bounds.end)-world_to_map(bounds.position))
		draw_rect(projected,Color("537e88") if kind=="water" else Color("626a51"))
		draw_rect(projected,Color("b3b59a"),false,1)
	for building in game.world.roof_objects:
		if is_instance_valid(building):
			var at := world_to_map(building.position)
			draw_rect(Rect2(at-Vector2(10,8),Vector2(20,16)),Color("806450"))
	draw_rect(area,SKIN.GOLD_LIGHT,false,2)
	var marker_positions: Array[Vector2] = []
	for index in entries.size():
		var entry: Dictionary = entries[index]
		var actual := world_to_map(entry.position)
		var at := actual
		for previous in marker_positions:
			if at.distance_to(previous)<29: at = previous+Vector2(30,0)
		marker_positions.append(at)
		if not at.is_equal_approx(actual): draw_line(actual,at,SKIN.GOLD_LIGHT,1)
		var chosen: bool = entry.id==selected_id
		var color: Color = Color("e8d39e") if entry.kind!="home" else Color("91cfa3")
		if chosen: draw_circle(at,20,Color("f6df9c55"))
		draw_circle(at,13,Color("171d23"))
		draw_arc(at,13,0,TAU,24,color,2,true)
		draw_string(ThemeDB.fallback_font,at+Vector2(-8,5),str(index+1),HORIZONTAL_ALIGNMENT_LEFT,-1,14,color)
		if chosen:
			var label_at := Vector2(clampf(at.x-50,area.position.x,area.end.x-220),clampf(at.y-40,area.position.y+24,area.end.y-24))
			draw_rect(Rect2(label_at-Vector2(5,20),Vector2(225,28)),Color("10151a"))
			draw_string(ThemeDB.fallback_font,label_at,str(entry.name),HORIZONTAL_ALIGNMENT_LEFT,215,17,color)
	var player_at := world_to_map(game.player.position)
	draw_circle(player_at,9,Color("071722"))
	draw_circle(player_at,6,Color("72d8ff"))
	draw_string(ThemeDB.fallback_font,player_at+Vector2(11,5),"SEN",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("a3e6ff"))
