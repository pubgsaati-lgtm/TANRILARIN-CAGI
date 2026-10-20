extends RefCounted

static func check(room) -> Dictionary:
	var start := Vector2i(23,19)
	var visited: Dictionary = {}
	var queue: Array[Vector2i] = []
	var points: Array[Vector2] = []
	var blocked_entry: bool = not room.walkable(room.ENTRY) or not room.walkable(Vector2(640,570))
	if not blocked_entry:
		queue.append(start)
		visited[start] = true
	var cursor := 0
	while cursor<queue.size():
		var cell: Vector2i = queue[cursor]
		cursor += 1
		points.append(Vector2(180+cell.x*20,190+cell.y*20))
		for direction in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var next: Vector2i = cell+direction
			if next.x<0 or next.x>46 or next.y<0 or next.y>20 or visited.has(next): continue
			if not room.walkable(Vector2(180+next.x*20,190+next.y*20)): continue
			visited[next] = true
			queue.append(next)
	var blocked: Array[int] = []
	for index in range(room.furniture.size()):
		var item: Dictionary = room.furniture[index]
		if int(item.type)==7: continue
		var reachable := false
		for point in points:
			if point.distance_to(Vector2(item.x,item.y))<=90:
				reachable = true
				break
		if not reachable: blocked.append(index)
	return {"entry_blocked":blocked_entry,"blocked":blocked}
