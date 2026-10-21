extends Node2D
## Draws material fragments with UV coordinates anchored to the complete surface.
var area := Rect2()
var exclusions: Array[Rect2] = []

func configure(rect: Rect2, holes: Array[Rect2], shader_material: ShaderMaterial) -> void:
	light_mask = 2
	area = rect
	exclusions = holes.duplicate()
	material = shader_material
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	queue_redraw()

static func subtract(rect: Rect2, hole: Rect2) -> Array[Rect2]:
	var result: Array[Rect2] = []
	var cut := rect.intersection(hole)
	if not cut.has_area():
		result.append(rect)
		return result
	for part in [Rect2(rect.position,Vector2(rect.size.x,cut.position.y-rect.position.y)),Rect2(Vector2(rect.position.x,cut.end.y),Vector2(rect.size.x,rect.end.y-cut.end.y)),Rect2(Vector2(rect.position.x,cut.position.y),Vector2(cut.position.x-rect.position.x,cut.size.y)),Rect2(Vector2(cut.end.x,cut.position.y),Vector2(rect.end.x-cut.end.x,cut.size.y))]:
		if part.has_area(): result.append(part)
	return result

func _draw() -> void:
	if not area.has_area(): return
	var pieces: Array[Rect2] = [area]
	for hole in exclusions:
		var next: Array[Rect2] = []
		for piece in pieces: next.append_array(subtract(piece,hole))
		pieces = next
	for piece in pieces:
		var points := PackedVector2Array([piece.position,Vector2(piece.end.x,piece.position.y),piece.end,Vector2(piece.position.x,piece.end.y)])
		var uv := PackedVector2Array()
		for point in points: uv.append((point-area.position)/area.size)
		draw_polygon(points,PackedColorArray([Color.WHITE]),uv)

