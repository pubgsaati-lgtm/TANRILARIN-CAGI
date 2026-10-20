extends RefCounted
## The walkable deck belongs beneath actors; only the lectern occludes them.
const TEXTURE = preload("res://assets/visual/props/stage.png")
const WIDTH := 160.0
const SPEAKER_OFFSET := Vector2(-25,-69)
const LECTERN_SOURCE := [
	Vector2(223,0),Vector2(326,0),Vector2(344,26),Vector2(330,41),
	Vector2(330,162),Vector2(324,180),Vector2(249,183),Vector2(229,170),
	Vector2(239,165),Vector2(239,35),Vector2(223,12)
]

static func install(world: Node2D, actors: Node2D, at: Vector2) -> Node2D:
	var factor := WIDTH / float(TEXTURE.get_width())
	var origin := Vector2(-TEXTURE.get_width()*0.5,-TEXTURE.get_height())
	var deck := Sprite2D.new()
	deck.name = "SermonStageDeck"
	deck.texture = TEXTURE
	deck.centered = false
	deck.position = at
	deck.offset = origin
	deck.scale = Vector2.ONE * factor
	deck.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	# Same canvas z as ground, after ground and before the sorted actors.
	world.add_child(deck)
	world.move_child(deck,actors.get_index())
	var lectern := Node2D.new()
	lectern.name = "SermonLecternForeground"
	var foot := (origin + Vector2(0,183))*factor
	lectern.position = at + Vector2(0,foot.y)
	var face := Polygon2D.new()
	face.name = "ClippedLectern"
	face.texture = TEXTURE
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var points := PackedVector2Array()
	for point in LECTERN_SOURCE:
		points.append((point+origin)*factor-Vector2(0,foot.y))
	face.polygon = points
	face.uv = PackedVector2Array(LECTERN_SOURCE)
	lectern.add_child(face)
	actors.add_child(lectern)
	return deck
