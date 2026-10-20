extends RefCounted
## Painted tools pivot around the handle grip; no synthetic arms or worktables.
static var cache: Dictionary = {}
const REGIONS := {
	"axe":Rect2i(0,0,418,602), "hoe":Rect2i(420,0,430,602),
	"hammer":Rect2i(850,0,404,602), "pick":Rect2i(0,602,500,652),
	"rod":Rect2i(500,602,300,652), "bow":Rect2i(850,602,404,652),
}
const GRIPS := {"axe":Vector2(280,480),"hoe":Vector2(600,480),"hammer":Vector2(1034,480),"pick":Vector2(250,1110),"rod":Vector2(604,1110),"bow":Vector2(987,920)}
const HEIGHTS := {"axe":27.0,"hoe":35.0,"hammer":23.0,"pick":29.0,"rod":40.0,"bow":30.0}

static func asset(kind: String) -> Dictionary:
	if cache.has(kind): return cache[kind]
	var source: Texture2D = load("res://assets/characters/work/held_tools.png")
	var image := source.get_image().get_region(REGIONS[kind])
	preload("res://scripts/CharacterVisual.gd").clean_alpha(image)
	var bounds := image.get_used_rect()
	var cropped := image.get_region(bounds)
	var scale_factor: float = HEIGHTS[kind]/bounds.size.y
	var grip: Vector2 = (GRIPS[kind]-Vector2(REGIONS[kind].position)-Vector2(bounds.position))*scale_factor
	var result := {"texture":ImageTexture.create_from_image(cropped),"size":Vector2(bounds.size)*scale_factor,"grip":grip}
	cache[kind] = result
	return result

static func paint(canvas: CanvasItem, origin: Vector2, tool: Dictionary) -> void:
	if tool.is_empty(): return
	var art := asset(tool.kind)
	canvas.draw_set_transform(origin+tool.grip,tool.angle,Vector2(tool.side,1))
	canvas.draw_texture_rect(art.texture,Rect2(-art.grip,art.size),false)
	canvas.draw_set_transform(Vector2.ZERO)
