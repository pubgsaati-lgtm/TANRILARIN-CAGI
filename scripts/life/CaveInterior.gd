extends RefCounted
## Logical room coordinates are independent of window resolution.
const SIZE := Vector2(1280,720)
const ENTRY := Vector2(640,635)
const SEAL := Vector2(640,170)
const FLOOR := [Vector2(470,150),Vector2(810,150),Vector2(1070,165),Vector2(1120,400),Vector2(1040,550),Vector2(720,600),Vector2(690,660),Vector2(590,660),Vector2(565,600),Vector2(220,550),Vector2(175,440),Vector2(175,200)]
const POOL := Rect2(120,190,330,230)
const PILLAR := Rect2(900,175,170,235)

static func walkable(point: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(point,PackedVector2Array(FLOOR)) and not POOL.grow(12).has_point(point) and not PILLAR.grow(12).has_point(point)

static func move(from: Vector2, motion: Vector2) -> Vector2:
	# Small substeps prevent tunnelling, including low frame rates.
	var point := from
	var count := maxi(1,ceili(motion.length()/6))
	var part := motion/count
	for index in range(count):
		var next := point+Vector2(part.x,0)
		if walkable(next): point = next
		next = point+Vector2(0,part.y)
		if walkable(next): point = next
	return point
