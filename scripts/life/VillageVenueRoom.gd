extends "res://scripts/life/VisitRoom.gd"
## Venue-only presentation; ordinary homes and shops retain VisitRoom behavior.
const EXIT_AREA := Rect2(570,590,140,38)
var ambient_clock := 0.0

func is_venue() -> bool:
	return door.get("kind","") == "venue"

func open(config: Dictionary) -> void:
	super.open(config)
	if is_venue():
		message = "WASD / yönler: yürü · E: yakındaki kişi / nesne · Tıkla: seç · Esc: çık"

func _process(delta: float) -> void:
	if visible: ambient_clock += delta
	super._process(delta)

func obstacles() -> Array[Rect2]:
	if door.get("venue","") == "inn":
		return [Rect2(450,315,330,105), Rect2(245,260,135,100),
			Rect2(930,245,130,145), Rect2(430,200,350,70)]
	return [Rect2(340,285,200,105), Rect2(765,260,210,150),
		Rect2(215,235,105,140), Rect2(985,250,80,145)]

func walkable(at: Vector2) -> bool:
	if not is_venue(): return super.walkable(at)
	if not Rect2(205,275,870,305).has_point(at): return false
	for obstacle in obstacles():
		if obstacle.grow(12).has_point(at): return false
	if visits != null:
		for entry in visits.life.chapter.room_people():
			if entry.get("seated",false) and Rect2(entry.position-Vector2(22,15),Vector2(44,30)).has_point(at): return false
	return true

func _gui_input(event: InputEvent) -> void:
	if not is_venue():
		super._gui_input(event)
		return
	if visits.life.quick.visible or (visits.life.panel != null and visits.life.panel.visible): return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if EXIT_AREA.has_point(event.position):
			visits.close()
		else:
			for entry in visits.life.chapter.room_people():
				var at: Vector2 = entry.position
				if Rect2(at-Vector2(30,65),Vector2(60,75)).has_point(event.position):
					visits.life.chapter.room_person(int(entry.person.data.id))
					accept_event()
					return
			for point in visits.life.chapter.room_points():
				if event.position.distance_to(point.position) < 42:
					visits.life.chapter.room_use(str(point.id))
					accept_event()
					return
			if walkable(event.position): target = event.position
		accept_event()

func furniture(kind: int, area: Rect2) -> void:
	var texture: Texture2D = visits.life.visuals.texture_for("furniture."+str(kind))
	if texture != null: draw_texture_rect(texture,area,false)

func _draw() -> void:
	if not is_venue():
		super._draw()
		return
	var inn: bool = door.get("venue","") == "inn"
	var state: Dictionary = visits.life.chapter.data()
	draw_rect(Rect2(0,0,1280,720),Color("131a20"))
	MATERIALS.surface(self,Rect2(180,155,920,430),"wood" if inn else "stone",Vector2(153,108))
	MATERIALS.surface(self,Rect2(180,135,920,140),"wall",Vector2(153,140),Color("dbc7a5") if inn else Color("a5b0ad"))
	if inn:
		MATERIALS.surface(self,Rect2(400,290,430,250),"carpet",Vector2(430,250),Color("b59b80"))
		furniture(1,Rect2(430,190,350,80))
		furniture(3,Rect2(245,260,135,100))
		furniture(4,Rect2(930,245,130,145))
		if int(state.get("feast_stage",0)) >= 2:
			draw_texture_rect(preload("res://assets/visual/village/supper_table.png"),Rect2(450,285,330,150),false)
		else:
			furniture(3,Rect2(450,315,170,105))
			furniture(3,Rect2(610,315,170,105))
		MATERIALS.warmth(self,Vector2(995,335),220,2.3+sin(ambient_clock*3.0)*0.2)
	else:
		furniture(6,Rect2(215,235,105,140))
		furniture(3,Rect2(340,285,200,105))
		draw_texture_rect(preload("res://assets/visual/village/millstone.png"),Rect2(765,230,210,180),false)
		furniture(5,Rect2(985,310,80,85))
		# Actual milling prop; state feedback is separate from the static painted machinery.
		var repaired: bool = bool(state.get("mill_repaired",false))
		if repaired:
			var axle:=Vector2(947,343)
			draw_arc(axle,13,0,TAU,24,Color("9a7545"),3,true)
			for spoke in range(6):
				var direction:=Vector2.from_angle(ambient_clock*1.5+spoke*TAU/6)
				draw_line(axle,axle+direction*12,Color("c29a62"),2,true)
		MATERIALS.warmth(self,Vector2(870,340),125,1.2+sin(ambient_clock*2.0)*0.3 if repaired else 0.35)
		draw_string(BODY_FONT,Vector2(740,228),"Çark çalışıyor" if repaired else "Çark durmuş · onarım bekliyor",HORIZONTAL_ALIGNMENT_CENTER,300,18,Color("e6d3a9"))
	var people: Array = visits.life.chapter.room_people()
	people.sort_custom(func(a,b): return a.position.y < b.position.y)
	var player_drawn := false
	for entry in people:
		var at: Vector2 = entry.position
		if not player_drawn and actor_position.y < at.y:
			draw_player()
			player_drawn = true
		var person = entry.person
		actor(person.data,at,3 if entry.get("seated",false) else 0,0,1.0 if entry.get("seated",false) else 0.0)
		draw_string(BODY_FONT,at+Vector2(-78,-68),str(person.data.name) if visits.known(person) else "Han konuğu" if inn else "Köylü",HORIZONTAL_ALIGNMENT_CENTER,156,16,Color("ffe2ac"))
	if not player_drawn: draw_player()
	var context_hint := ""
	for point in visits.life.chapter.room_points():
		var at: Vector2 = point.position
		var nearby: bool = actor_position.distance_to(at) <= 105
		if nearby:
			context_hint="E · "+str(point.label)+"   |   Esc · Çıkış"
		else:
			draw_string(BODY_FONT,at+Vector2(-110,32),str(point.label),HORIZONTAL_ALIGNMENT_CENTER,220,17,Color("c5b494"))
	draw_string(TITLE_FONT,Vector2(190,82),"Karakuyu Hanı" if inn else "Karakuyu Değirmeni",HORIZONTAL_ALIGNMENT_LEFT,900,28,Color("f6dfb6"))
	var subtitle := "Ocak sıcak; ortak sofrada köyün sesi var." if inn else "Teslim defterini incele, durmuş çarkı yeniden işler hâle getir."
	if inn and int(state.get("feast_stage",0)) >= 2: subtitle = "Ortak sofra hazır · ekmek ve erzak masaya kondu."
	draw_string(BODY_FONT,Vector2(190,112),subtitle,HORIZONTAL_ALIGNMENT_LEFT,900,19,Color("bdad92"))
	draw_style_box(preload("res://scripts/V08Skin.gd").panel(),EXIT_AREA)
	draw_string(BODY_FONT,EXIT_AREA.position+Vector2(5,26),"Çıkış · Esc",HORIZONTAL_ALIGNMENT_CENTER,130,19,Color("f6dfb6"))
	draw_string(BODY_FONT,Vector2(190,670),context_hint if not context_hint.is_empty() and message.begins_with("WASD") else message,HORIZONTAL_ALIGNMENT_LEFT,940,18,Color("ded0b8"))

func draw_player() -> void:
	super.draw_player()
