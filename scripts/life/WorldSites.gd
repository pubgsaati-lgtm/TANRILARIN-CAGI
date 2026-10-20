extends RefCounted

const CEMETERY := Rect2(1360,120,420,250)

static func grave(slot: int) -> Vector2:
	return CEMETERY.position+Vector2(40+(slot%8)*48,55+int(slot/8)*48)
