extends RefCounted

const MATERIALS = preload("res://scripts/visual/MainInteriorMaterials.gd")

static func walls(kind: String) -> Array[Rect2]:
	var result: Array[Rect2] = []
	if kind in ["village_house","dergah","tekke"]:
		result.append(Rect2(430,190,14,170))
		result.append(Rect2(430,460,14,65))
	if kind in ["dergah","tekke"]:
		result.append(Rect2(850,190,14,170))
		result.append(Rect2(850,460,14,65))
	if kind in ["mescit","tekke"]:
		for column in [340,940]:
			for row in [265,465]: result.append(Rect2(column,row,18,18))
	return result

static func paint(canvas: CanvasItem, kind: String, room_id: String = "") -> void:
	if kind == "house": return
	var tone: Color = {"village_house":Color("78634c"),"mescit":Color("486858"),"dergah":Color("714442"),"tekke":Color("46566a")}.get(kind,Color("78634c"))
	canvas.draw_rect(Rect2(470,260,340,270),tone)
	MATERIALS.surface(canvas, Rect2(470,260,340,270), "carpet", Vector2(170,135), Color(tone.r*1.5,tone.g*1.5,tone.b*1.5,0.65))
	canvas.draw_rect(Rect2(480,270,320,250),Color("c5aa72"),false,3)
	for row in range(5):
		for column in range(4):
			var center := Vector2(510+column*85,300+row*45)
			canvas.draw_polyline(PackedVector2Array([center+Vector2(-15,0),center+Vector2(0,-10),center+Vector2(15,0),center+Vector2(0,10),center+Vector2(-15,0)]),Color("baa06a"),1)
	for wall in walls(kind):
		var imported: bool = preload("res://scripts/visual/ImportedMaterials.gd").surface(canvas,room_id,"wall",wall) if not room_id.is_empty() else false
		canvas.draw_rect(wall.grow(3),Color("302b28"),not imported,3)
		if not imported:
			canvas.draw_rect(wall,Color("a69778"))
			MATERIALS.surface(canvas, wall, "wall", Vector2(120,90), Color(0.9,0.85,0.75,1))
		canvas.draw_line(wall.position,wall.position+Vector2(wall.size.x,0),Color("e0c79a"),2)
	if kind in ["dergah","tekke"]:
		canvas.draw_rect(Rect2(880,220,180,75),Color("51483b"))
		canvas.draw_rect(Rect2(890,230,160,55),Color("94846a"))
		for index in range(4):
			canvas.draw_circle(Vector2(910+index*38,250),12,Color("c3ac78"))
		canvas.draw_rect(Rect2(225,240,165,100),Color("513f3e"))
		canvas.draw_rect(Rect2(235,250,145,80),Color("9b8565"),false,2)
	if kind in ["mescit","tekke"]:
		canvas.draw_arc(Vector2(640,240),44,PI,TAU,24,Color("d7bd80"),5)
		canvas.draw_rect(Rect2(594,240,92,12),Color("d7bd80"))
	for at in [Vector2(215,210),Vector2(1060,210)]:
		MATERIALS.warmth(canvas,at,95,1.2)
		canvas.draw_circle(at,5,Color("ffd487"))

# A* is shared by all indoor NPCs. Previously each path request rebuilt 987
# cells and checked all furniture/collision strokes again: huge entry-time stalls.
static func route(room, origin: Vector2, destination: Vector2, actor_id: String = "") -> PackedVector2Array:
	var room_id: String = str(room.life.home_id) if room.life!=null else ""
	var strokes_hash: int = hash(room.life.interiors.collision_paths.get(room_id,[])) if room.life!=null else 0
	var fingerprint: String = preload("res://scripts/life/FurnitureSeats.gd").layout_signature(room.furniture)+":"+str(room.building_kind())+":"+room_id+":"+str(strokes_hash)+":"+str(room.interior_walls())+":"+str(room.current_floor)
	var grid: AStarGrid2D = room.guest_nav_grid
	if grid==null or room.guest_nav_signature!=fingerprint:
		grid = AStarGrid2D.new()
		grid.region = Rect2i(0,0,47,21)
		grid.cell_size = Vector2(20,20)
		grid.offset = Vector2(180,190)
		grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
		grid.update()
		for row in range(21):
			for column in range(47):
				var cell: Vector2i = Vector2i(column,row)
				if not room.walkable(grid.get_point_position(cell)): grid.set_point_solid(cell,true)
		room.guest_nav_grid = grid
		room.guest_nav_signature = fingerprint
	var start: Vector2i = Vector2i(clampi(roundi((origin.x-180)/20),0,46),clampi(roundi((origin.y-190)/20),0,20))
	var target: Vector2i = Vector2i(clampi(roundi((destination.x-180)/20),0,46),clampi(roundi((destination.y-190)/20),0,20))
	if grid.is_point_solid(start) or grid.is_point_solid(target): return PackedVector2Array()
	# Temporarily block occupied cells; never mutate the cached room layout.
	var blocked: Array[Vector2i]=[]
	if not actor_id.is_empty():
		var bodies: Array[Vector2]=[room.actor_position]
		for guest in room.guest_frame:
			if str(guest.id)!=actor_id and room.guest_positions.has(str(guest.id)): bodies.append(room.guest_foot(guest))
		for body in bodies:
			var center=Vector2i(roundi((body.x-180)/20),roundi((body.y-190)/20))
			for y in range(center.y-2,center.y+3):
				for x in range(center.x-2,center.x+3):
					var cell=Vector2i(x,y)
					if not grid.is_in_boundsv(cell) or cell==start or grid.is_point_solid(cell): continue
					if grid.get_point_position(cell).distance_to(body)<28:
						grid.set_point_solid(cell,true)
						blocked.append(cell)
	var path=PackedVector2Array() if grid.is_point_solid(target) else grid.get_point_path(start,target)
	for cell in blocked: grid.set_point_solid(cell,false)
	return path
