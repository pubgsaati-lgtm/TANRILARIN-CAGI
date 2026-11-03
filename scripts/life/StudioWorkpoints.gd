extends RefCounted
const CONFIG=preload("res://scripts/visual/ActionStudioRuntime.gd")
static func world(item: Dictionary, point: Dictionary) -> Vector2:
	var local=Vector2(float(point.x)*(-1 if item.get("flip_x",false) else 1),float(point.y)*(-1 if item.get("flip_y",false) else 1))
	return Vector2(item.x,item.y)+local.rotated(deg_to_rad(float(item.get("angle",0))))
static func find(room, kind: String, object_id: String = "") -> Dictionary:
	if room.life==null: return {}
	var entry=CONFIG.data().rooms.get(room.life.home_id,{})
	if not entry is Dictionary or not entry.get("points",[]) is Array: return {}
	for point in entry.get("points",[]):
		if not point is Dictionary or point.get("kind")!=kind: continue
		if not object_id.is_empty() and point.get("object")!=object_id: continue
		for item in room.furniture:
			if str(item.get("studio_id",item.get("id","")))!=str(point.get("object","")): continue
			if not (point.get("x") is int or point.get("x") is float) or not (point.get("y") is int or point.get("y") is float): continue
			var at=world(item,point)
			return {"x":at.x,"y":at.y,"facing":clampi(int(point.get("facing",3)),0,7),"id":str(point.get("id",""))}
	# A tea sideboard supplies defaults; explicit toolkit points above always win.
	if kind in ["pickup","prepare","return"] and object_id.is_empty():
		for item in room.furniture:
			if not str(item.get("asset","")).ends_with("/tea_service_table.png"): continue
			var rect: Rect2=room._item_rect(item)
			var at=tea_approach(room,rect)
			return {"x":at.x,"y":at.y,"facing":3,"id":"tea_service_table"}
	return {}

static func stages(room, kind: String, fallback: Vector2) -> Array:
	var sequence: Array=[]
	if kind=="tea":
		for item in room.furniture:
			if not str(item.get("asset","")).ends_with("/tea_service_table.png"): continue
			var rect: Rect2=room._item_rect(item)
			var at=tea_approach(room,rect)
			for phase in ["pickup","work","return"]:
				sequence.append({"type":phase,"authored":true,"x":at.x,"y":at.y,"facing":3})
			return sequence
	var pickup=find(room,"pickup") if kind!="clean" else {}
	if not pickup.is_empty(): sequence.append({"type":"pickup","authored":true,"x":pickup.x,"y":pickup.y,"facing":pickup.facing})
	var work=find(room,kind if kind in ["fuel","clean"] else "prepare")
	sequence.append({"type":"work","authored":not work.is_empty(),"x":float(work.get("x",fallback.x)),"y":float(work.get("y",fallback.y)),"facing":int(work.get("facing",3))})
	var drop=find(room,"return") if kind!="clean" else {}
	if not drop.is_empty(): sequence.append({"type":"return","authored":true,"x":drop.x,"y":drop.y,"facing":drop.facing})
	return sequence
static func broken(room, kinds: Array) -> bool:
	var entry=CONFIG.data().rooms.get(room.life.home_id,{})
	if not entry is Dictionary or not entry.get("points",[]) is Array: return false
	for point in entry.get("points",[]):
		if point is Dictionary and point.get("kind") in kinds and not room.furniture.any(func(item): return str(item.get("studio_id",item.get("id","")))==str(point.get("object",""))): return true
	return false

static func tea_approach(room, rect: Rect2) -> Vector2:
	var front=Vector2(rect.get_center().x,rect.end.y)
	for depth in [24,40,56,72,88,104,120]:
		for side in [0,-24,24,-48,48,-72,72]:
			var at=front+Vector2(side,depth)
			if not room.walkable(at): continue
			if room.ENTRY.distance_to(at)<=12 or not room.guest_route(room.ENTRY,at).is_empty(): return at
	return front+Vector2(0,24)
