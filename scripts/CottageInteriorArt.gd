extends RefCounted

const INK := Color("282726")
const WOOD := Color("5c4230")
const EDGE := Color("a87d4c")
const PBR_WOOD := preload("res://assets/graphics/materials/wood_albedo_ao.png")

static func room(canvas: CanvasItem, area: Rect2) -> void:
	canvas.draw_rect(area.grow(18),Color("171c20"))
	canvas.draw_rect(area,Color("594735"))
	for row in range(18):
		var plank_y: float = area.position.y+row*28
		if plank_y >= area.end.y: break
		for column in range(9):
			var plank_x: float = area.position.x+column*120-(60 if row%2 else 0)
			var plank := Rect2(plank_x,plank_y,118,26).intersection(area)
			if not plank.has_area(): continue
			var shade: float = float(posmod(row*13+column*7,5))*0.022
			canvas.draw_rect(plank,Color("826342").lightened(shade))
			canvas.draw_rect(Rect2(plank.position,Vector2(plank.size.x,2)),Color("a37e52"))
			if plank.size.x > 30:
				canvas.draw_rect(Rect2(plank.position+Vector2(7,12),Vector2(plank.size.x-17,1)),Color("725337"))
				canvas.draw_rect(Rect2(plank.position+Vector2(4,4),Vector2(2,2)),Color("4a3e31"))
	# A genuine wood-grain PNG layer keeps existing planks and furniture hitboxes.
	canvas.draw_texture_rect(PBR_WOOD,Rect2(area.position.x,area.position.y+73,area.size.x,area.size.y-76),true,Color(1.0,0.96,0.91,0.75))
	canvas.draw_rect(Rect2(area.position.x-10,area.position.y-32,area.size.x+20,82),Color("4b4c44"))
	for row in range(4):
		for column in range(24):
			var brick := Rect2(area.position.x+column*40+(18 if row%2 else 0),area.position.y-27+row*18,37,15)
			if brick.end.x <= area.end.x:
				canvas.draw_rect(brick,Color("747363") if (row+column)%3 else Color("82806a"))
	for beam_x in [area.position.x,area.position.x+190,area.position.x+475,area.end.x-190,area.end.x-12]:
		canvas.draw_rect(Rect2(beam_x,area.position.y-35,12,88),WOOD)
		canvas.draw_rect(Rect2(beam_x+2,area.position.y-32,3,82),EDGE)
	canvas.draw_rect(Rect2(area.position.x-10,area.position.y-36,area.size.x+20,10),WOOD)
	canvas.draw_rect(Rect2(area.position.x,area.position.y+46,area.size.x,10),WOOD)
	for window_x in [430,720]:
		canvas.draw_rect(Rect2(window_x,area.position.y-18,72,55),INK)
		canvas.draw_rect(Rect2(window_x+6,area.position.y-13,60,42),Color("7e9b95"))
		canvas.draw_rect(Rect2(window_x+8,area.position.y-11,20,36),Color("afc4ad"))
		canvas.draw_rect(Rect2(window_x+33,area.position.y-15,5,48),WOOD)
		canvas.draw_rect(Rect2(window_x+4,area.position.y+8,64,4),WOOD)
		canvas.draw_rect(Rect2(window_x-5,area.position.y+33,82,8),EDGE)
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(window_x+5,area.position.y+56),Vector2(window_x+65,area.position.y+56),Vector2(window_x+160,area.position.y+164),Vector2(window_x+65,area.position.y+164)]),Color("f8df9b0b"))
	for wall_x in [area.position.x-12,area.end.x]:
		canvas.draw_rect(Rect2(wall_x,area.position.y+46,12,area.size.y-35),WOOD)
		canvas.draw_rect(Rect2(wall_x+3,area.position.y+48,3,area.size.y-40),EDGE)
	canvas.draw_rect(Rect2(area.position.x-12,area.end.y-3,405,14),WOOD)
	canvas.draw_rect(Rect2(720,area.end.y-3,area.end.x-708,14),WOOD)
	canvas.draw_rect(Rect2(560,area.end.y-3,160,14),Color("a98a5c"))
	canvas.draw_rect(Rect2(576,area.end.y+11,128,5),Color("635745"))
	canvas.draw_rect(Rect2(585,area.end.y-41,110,30),Color("544b38"))
	for stripe in range(8): canvas.draw_rect(Rect2(590+stripe*13,area.end.y-38,5,24),Color("8b7851"))
	canvas.draw_rect(Rect2(266,94,68,5),EDGE)
	canvas.draw_rect(Rect2(276,99,48,49),Color("775243"))
	canvas.draw_rect(Rect2(280,102,40,41),Color("4e3935"))
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(300,108),Vector2(313,121),Vector2(300,136),Vector2(287,121)]),Color("b19a67"))
	canvas.draw_rect(Rect2(298,114,4,15),Color("684d3c"))
	for fringe in range(6): canvas.draw_rect(Rect2(278+fringe*8,148,3,4),Color("b19a67"))
	for bundle in range(3):
		canvas.draw_rect(Rect2(984+bundle*24,100,3,20),Color("a59162"))
		canvas.draw_rect(Rect2(980+bundle*24,118,11,20+bundle*3),Color("52654b"))
		canvas.draw_rect(Rect2(984+bundle*24,124,3,12),Color("88916a"))
	canvas.draw_rect(Rect2(area.position.x,area.position.y+56,area.size.x,13),Color("171c1e25"))
	for edge in range(3): canvas.draw_rect(area.grow(-edge*7),Color("151b2110"),false,7)

static func furniture(canvas: CanvasItem, kind: int, area: Rect2, lit: bool, opened: bool) -> void:
	var origin := area.position
	var size := area.size
	if kind != 7: canvas.draw_rect(Rect2(origin+Vector2(5,7),size),Color("181c1c55"))
	canvas.draw_rect(area,INK)
	match kind:
		9:
			canvas.draw_rect(area.grow(-2),Color("6f3541"))
			canvas.draw_rect(area.grow(-6),Color("a75c57"))
			canvas.draw_rect(area.grow(-8),Color("d5b06a"),false,1)
		8:
			canvas.draw_rect(area.grow(-3),Color("6e7f70"))
			for shelf in range(3):
				canvas.draw_rect(Rect2(origin+Vector2(5,12+shelf*20),Vector2(size.x-10,4)),EDGE)
				for jar in range(3):
					canvas.draw_rect(Rect2(origin+Vector2(8+jar*15,4+shelf*20),Vector2(10,8)),[Color("b87745"),Color("9da56c"),Color("d1bc8e")][jar])
		0:
			canvas.draw_rect(area.grow(-4),WOOD)
			canvas.draw_rect(Rect2(origin+Vector2(8,9),size-Vector2(16,18)),Color("c2b292"))
			canvas.draw_rect(Rect2(origin+Vector2(12,10),Vector2(size.x-24,18)),Color("dfd0ab"))
			canvas.draw_rect(Rect2(origin+Vector2(11,31),Vector2(size.x-22,size.y-42)),Color("667976"))
			canvas.draw_rect(Rect2(origin+Vector2(13,33),Vector2(size.x-26,4)),Color("9ca997"))
			for stripe in range(3): canvas.draw_rect(Rect2(origin+Vector2(18+stripe*28,39),Vector2(3,maxf(2,size.y-52))),Color("7d9086"))
			canvas.draw_rect(Rect2(origin,Vector2(size.x,6)),EDGE)
			canvas.draw_rect(Rect2(origin+Vector2(0,size.y-6),Vector2(size.x,6)),EDGE)
		1,2:
			canvas.draw_rect(area.grow(-3),WOOD)
			canvas.draw_rect(Rect2(origin+Vector2(5,5),Vector2(size.x-10,12)),Color("926343"))
			canvas.draw_rect(Rect2(origin+Vector2(9,20),size-Vector2(18,28)),Color("a87c53"))
			canvas.draw_rect(Rect2(origin+Vector2(12,22),Vector2(size.x-24,4)),Color("c59866"))
			canvas.draw_rect(Rect2(origin+Vector2(3,13),Vector2(6,size.y-16)),EDGE)
			canvas.draw_rect(Rect2(origin+Vector2(size.x-9,13),Vector2(6,size.y-16)),EDGE)
			if kind == 1: canvas.draw_rect(Rect2(origin+Vector2(size.x/2,22),Vector2(2,size.y-30)),WOOD)
		3:
			canvas.draw_rect(area.grow(-3),Color("937049"))
			for stripe in range(4): canvas.draw_rect(Rect2(origin+Vector2(5,8+stripe*14),Vector2(size.x-10,2)),Color("624a34"))
			canvas.draw_rect(Rect2(origin+Vector2(8,5),Vector2(size.x-16,2)),Color("c49b65"))
			canvas.draw_rect(Rect2(origin+Vector2(14,18),Vector2(24,17)),Color("d1c09c"))
			canvas.draw_rect(Rect2(origin+Vector2(17,21),Vector2(18,11)),Color("827457"))
			canvas.draw_rect(Rect2(origin+Vector2(size.x-25,20),Vector2(10,13)),Color("d6b871"))
			canvas.draw_rect(Rect2(origin+Vector2(size.x-22,15),Vector2(4,8)),Color("f9db8f"))
		4:
			canvas.draw_rect(area.grow(-3),Color("6d6c60"))
			for brick in range(5): canvas.draw_rect(Rect2(origin+Vector2(5+brick*17,5),Vector2(14,10)),Color("94907a"))
			canvas.draw_rect(Rect2(origin+Vector2(13,18),size-Vector2(26,26)),Color("292b2a"))
			canvas.draw_rect(Rect2(origin+Vector2(19,size.y-17),Vector2(size.x-38,6)),WOOD)
			if lit:
				for flame in range(5):
					var flame_y: float = 26+(flame%2)*6
					canvas.draw_rect(Rect2(origin+Vector2(22+flame*10,flame_y),Vector2(8,size.y-flame_y-14)),Color("dc8b40"))
					canvas.draw_rect(Rect2(origin+Vector2(24+flame*10,flame_y+7),Vector2(4,maxf(3,size.y-flame_y-22))),Color("f2cb75"))
			canvas.draw_rect(Rect2(origin+Vector2(-4,size.y-6),Vector2(size.x+8,9)),Color("96917b"))
		5:
			canvas.draw_rect(area.grow(-3),Color("88613c"))
			canvas.draw_rect(Rect2(origin+Vector2(4,4),Vector2(size.x-8,size.y*0.4)),Color("a67c4c") if not opened else Color("302c26"))
			for strap in [12,size.x-18]: canvas.draw_rect(Rect2(origin+Vector2(strap,3),Vector2(5,size.y-6)),Color("54584f"))
			canvas.draw_rect(Rect2(origin+Vector2(size.x/2-4,size.y/2-3),Vector2(8,9)),Color("ceae6d"))
			if opened: canvas.draw_rect(Rect2(origin+Vector2(0,-9),Vector2(size.x,10)),EDGE)
		6:
			canvas.draw_rect(area.grow(-3),WOOD)
			for book in range(12):
				var book_x: float = 6+book*7
				if book_x+5 > size.x-3: break
				canvas.draw_rect(Rect2(origin+Vector2(book_x,6),Vector2(5,size.y-15)),[Color("73867c"),Color("b08b5e"),Color("955c4c")][book%3])
				canvas.draw_rect(Rect2(origin+Vector2(book_x,10),Vector2(5,2)),Color("d3b77c"))
			canvas.draw_rect(Rect2(origin+Vector2(0,size.y-7),Vector2(size.x,7)),EDGE)
		7:
			canvas.draw_rect(area,Color("694b3e"))
			canvas.draw_rect(area.grow(-5),Color("b19360"))
			canvas.draw_rect(area.grow(-9),Color("6f7660"))
			canvas.draw_rect(area.grow(-14),Color("404d49"))
			var center := area.get_center()
			canvas.draw_colored_polygon(PackedVector2Array([center+Vector2(0,-32),center+Vector2(48,0),center+Vector2(0,32),center+Vector2(-48,0)]),Color("b29561"))
			canvas.draw_colored_polygon(PackedVector2Array([center+Vector2(0,-20),center+Vector2(31,0),center+Vector2(0,20),center+Vector2(-31,0)]),Color("795746"))
			for fringe in range(int(size.x/10)):
				canvas.draw_rect(Rect2(origin+Vector2(fringe*10,0),Vector2(3,5)),Color("d0b783"))
				canvas.draw_rect(Rect2(origin+Vector2(fringe*10,size.y-5),Vector2(3,5)),Color("d0b783"))
