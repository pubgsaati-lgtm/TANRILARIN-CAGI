extends RefCounted
## Editor-authored, precise 2D line barriers. Saved maps/rooms without paths are unchanged.
const MAX_STROKES := 128
const MAX_POINTS := 512

static func valid_paths(value: Variant, max_x: float, max_y: float, map_scope := false) -> bool:
	if value == null: return true
	if not value is Dictionary: return false
	if value.size() > 100: return false
	for key in value:
		if not key is String or key.is_empty() or key.length() > 120: return false
		if map_scope and key not in ["karakuyu", "sile"]: return false
		if not map_scope and key in ["__proto__", "constructor", "prototype"]: return false
		var strokes = value[key]
		if not strokes is Array or strokes.size() > MAX_STROKES: return false
		var ids: Array = []
		for stroke in strokes:
			if not valid_stroke(stroke, max_x, max_y): return false
			if stroke.id in ids: return false
			ids.append(stroke.id)
	return true

static func valid_stroke(stroke: Variant, max_x: float, max_y: float) -> bool:
	if not stroke is Dictionary: return false
	if not stroke.get("id") is String or stroke.id.is_empty() or stroke.id.length() > 80: return false
	if stroke.has("owner_id") and (not stroke.owner_id is String or stroke.owner_id.is_empty() or stroke.owner_id.length() > 120): return false
	var thick = stroke.get("width")
	if not (thick is int or thick is float) or not is_finite(float(thick)) or thick < 2 or thick > 16: return false
	var points = stroke.get("points")
	if not points is Array or points.size() < 2 or points.size() > MAX_POINTS: return false
	var last := Vector2.ZERO
	var has_segment := false
	for index in range(points.size()):
		var p = points[index]
		if not p is Array or p.size() != 2: return false
		for n in p:
			if not (n is int or n is float) or not is_finite(float(n)): return false
		var at := Vector2(float(p[0]),float(p[1]))
		if at.x < 0 or at.x > max_x or at.y < 0 or at.y > max_y: return false
		if index > 0 and last.distance_to(at) >= 1: has_segment = true
		last = at
	return has_segment

static func point_distance(point: Vector2, a: Vector2, b: Vector2) -> float:
	var step := b-a
	var scalar := clampf((point-a).dot(step)/step.length_squared(),0.0,1.0) if step.length_squared() > 0.0001 else 0.0
	return point.distance_to(a+step*scalar)

static func blocks(strokes: Array, point: Vector2, radius := 9.0) -> bool:
	for stroke in strokes:
		var vertices: Array = stroke.get("points",[])
		for index in range(1,vertices.size()):
			var a := Vector2(float(vertices[index-1][0]),float(vertices[index-1][1]))
			var b := Vector2(float(vertices[index][0]),float(vertices[index][1]))
			if point_distance(point,a,b) <= float(stroke.get("width",4))/2.0+radius:
				return true
	return false

static func add_map_shapes(root: Node2D, paths: Array) -> void:
	for stroke in paths:
		var points: Array = stroke.points
		for i in range(1,points.size()):
			var a := Vector2(float(points[i-1][0]),float(points[i-1][1]))
			var b := Vector2(float(points[i][0]),float(points[i][1]))
			if a.distance_to(b) < 0.5: continue
			var wall := StaticBody2D.new()
			wall.collision_layer = 2
			wall.collision_mask = 0
			wall.position = (a+b)*0.5
			var form := CapsuleShape2D.new()
			form.radius = float(stroke.width)*0.5
			form.height = maxf(form.radius*2.0,a.distance_to(b)+float(stroke.width))
			var collider := CollisionShape2D.new()
			collider.shape = form
			collider.rotation = (b-a).angle()+PI/2.0
			wall.add_child(collider)
			root.add_child(wall)

static func mark_navigation(grid: AStarGrid2D, paths: Array) -> void:
	# Navigation uses 32px cells; collision shapes remain exact regardless of grid.
	if grid == null: return
	var region: Rect2i = grid.region
	var size: Vector2 = grid.cell_size
	for stroke in paths:
		var points: Array = stroke.points
		for i in range(1,points.size()):
			var a := Vector2(float(points[i-1][0]),float(points[i-1][1]))
			var b := Vector2(float(points[i][0]),float(points[i][1]))
			var margin: float = float(stroke.width)*0.5+size.length()*0.5
			var left := maxi(region.position.x,int(floorf((minf(a.x,b.x)-margin)/size.x)))
			var right := mini(region.end.x-1,int(ceilf((maxf(a.x,b.x)+margin)/size.x)))
			var top := maxi(region.position.y,int(floorf((minf(a.y,b.y)-margin)/size.y)))
			var bottom := mini(region.end.y-1,int(ceilf((maxf(a.y,b.y)+margin)/size.y)))
			for x in range(left,right+1):
				for y in range(top,bottom+1):
					var center := Vector2((x+0.5)*size.x,(y+0.5)*size.y)
					if point_distance(center,a,b)<=margin:
						grid.set_point_solid(Vector2i(x,y),true)
