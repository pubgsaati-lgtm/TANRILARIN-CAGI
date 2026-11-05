extends RefCounted
## Geometry shared by all floorplans; the owning room clips the projection.
static func patches(window: Vector2, bounds: Rect2, sun: float, slant: float = 0.48) -> Array:
	var result: Array = []
	var length := lerpf(210.0,310.0,sun)
	var clip := PackedVector2Array([bounds.position,Vector2(bounds.end.x,bounds.position.y),bounds.end,Vector2(bounds.position.x,bounds.end.y)])
	for strip in range(4):
		for segment in range(24):
			var t := float(segment)/24.0
			var next := float(segment+1)/24.0
			var start := Vector2(window.x-40+strip*22,bounds.position.y)
			var a := start+Vector2(length*t*slant,length*t)
			var b := start+Vector2(length*next*slant,length*next)
			var polygon := PackedVector2Array([a,a+Vector2(17,0),b+Vector2(17,0),b])
			for part in Geometry2D.intersect_polygons(polygon,clip):
				# Clipping on a room edge can return a line or duplicate vertices.
				if part.size()<3 or Geometry2D.triangulate_polygon(part).is_empty(): continue
				result.append({"polygon":part,"alpha":pow(1.0-t,1.6)*0.75})
	return result
