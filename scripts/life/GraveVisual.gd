extends Node2D
var life
func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var area: Rect2 = life.zones.bounds(life.state.data.region_id,"cemetery")
	var barriers: Array[Rect2] = []
	# Ground footprints follow the painted fence; the central entrance stays open.
	for relative in [Rect2(0.035,0.12,0.93,0.045),Rect2(0.025,0.14,0.055,0.80),Rect2(0.92,0.14,0.055,0.80),Rect2(0.025,0.90,0.405,0.045),Rect2(0.57,0.90,0.405,0.045)]:
		var footprint := Rect2(area.position+relative.position*area.size,relative.size*area.size)
		barriers.append(footprint)
		var body := StaticBody2D.new()
		body.collision_layer = 2
		body.collision_mask = 0
		body.position = footprint.get_center()
		var collider := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = footprint.size
		collider.shape = shape
		body.add_child(collider)
		add_child(body)
	life.game.world.set_meta("cemetery_barriers",barriers)
static func record_visible(record: Dictionary, region: String) -> bool:
	return record.get("region", "") == region and bool(record.get("buried",false))
func _process(_delta: float) -> void: queue_redraw()
func _draw() -> void:
	var area: Rect2 = life.zones.bounds(life.state.data.region_id,"cemetery")
	draw_texture_rect(preload("res://assets/visual/village/cemetery_perimeter.png"),area,false)
	for record in life.powers.data().deaths.values():
		if record.get("region","")!=life.state.data.region_id: continue
		var at: Vector2 = life.burials.position_for(record)
		if not record.buried:
			_draw_ceremony(record,at)
			continue
		var stone: Texture2D = preload("res://assets/visual/village/gravestone.png")
		var size := stone.get_size() * (32.0 / stone.get_height())
		draw_texture_rect(stone,Rect2(at-Vector2(size.x*0.5,size.y-5),size),false)
		if life.game.player.position.distance_to(at)<110:
			draw_string(ThemeDB.fallback_font,at+Vector2(-20,-35),str(record.name)+" · E",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("e2d4a8"))
func _draw_ceremony(record: Dictionary, at: Vector2) -> void:
	var stage: String = str(record.get("funeral_stage","queued"))
	if stage in ["queued","done"]: return
	var elapsed: float = maxf(0,life.state.now()-float(record.stage_at))
	var progress: float = clampf(elapsed/maxf(1,life.funerals.duration(stage)),0,1)
	if stage!="carry":
		paint_ellipse(at,Vector2(29,13),Color("49362b"))
		if stage=="dig":
			paint_ellipse(at,Vector2(25,10)*maxf(0.2,progress),Color("211b18"))
			bearer(at+Vector2(-39,8),sin(elapsed*3))
			var grip := at+Vector2(-30,-10)
			var tip := grip+Vector2(19,18+sin(elapsed*3)*10)
			draw_line(grip,tip,Color("b79b6b"),3)
			draw_rect(Rect2(tip-Vector2(4,2),Vector2(9,7)),Color("8d9390"))
	if stage in ["carry","dig","lower"]:
		var body: Vector2 = life.funerals.body_position(record)
		if stage=="dig": body += Vector2(0,29)
		if stage=="carry":
			for offset in [Vector2(-30,12),Vector2(30,12)]: bearer(body+offset,sin(elapsed*3))
			draw_line(body+Vector2(-37,2),body+Vector2(37,2),Color("aa906b"),4)
		if stage=="lower": body.y += progress*6
		var shade := Color("f3f0e6").lerp(Color("a39e91"),progress*0.35 if stage=="lower" else 0)
		paint_ellipse(body,Vector2(26,8),shade)
		for x in [-17,0,17]: draw_line(body+Vector2(x,-6),body+Vector2(x,6),Color("c9c5b9"),1)
	if stage in ["cover","prayer","amin"]:
		paint_ellipse(at,Vector2(28,12),Color("8a6a49"))
		if stage=="cover":
			bearer(at+Vector2(-39,8),sin(elapsed*3))
			for i in range(7): draw_circle(at+Vector2(-18+i*6,sin(float(i))*5),2,Color("b29464"))
	if stage in ["prayer","amin"]:
		bearer(at+Vector2(0,35),0)
		draw_line(at+Vector2(-7,18),at+Vector2(-4,12),Color("d7b58d"),3)
		draw_line(at+Vector2(7,18),at+Vector2(4,12),Color("d7b58d"),3)
	draw_string(ThemeDB.fallback_font,at+Vector2(-35,-40),str(record.name),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("e2d4a8"))
func paint_ellipse(at: Vector2, radius: Vector2, color: Color) -> void:
	var polygon := PackedVector2Array()
	for i in range(25): polygon.append(at+Vector2(cos(TAU*i/24.0),sin(TAU*i/24.0))*radius)
	draw_colored_polygon(polygon,color)
func bearer(at: Vector2, step: float) -> void:
	draw_line(at+Vector2(-4,-6),at+Vector2(-5+step*2,1),Color("383831"),3)
	draw_line(at+Vector2(4,-6),at+Vector2(5-step*2,1),Color("383831"),3)
	draw_rect(Rect2(at+Vector2(-7,-21),Vector2(14,16)),Color("687568"))
	draw_circle(at+Vector2(0,-26),5,Color("d7b58d"))
