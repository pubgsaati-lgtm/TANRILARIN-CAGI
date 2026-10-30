extends SceneTree
func _initialize() -> void:
	var motion = load("res://scripts/visual/FounderAnimation.gd").new()
	if not motion.has_method("travel"):
		push_error("Distance-driven eight-direction movement is missing")
		quit(1)
		return
	var directions: Array = []
	for vector in [Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2(1,1),Vector2(-1,1),Vector2(1,-1),Vector2(-1,-1)]:
		directions.append(motion.direction(vector))
	var unique: Dictionary = {}
	for value in directions: unique[value] = true
	var ok: bool = unique.size()==8 and directions.slice(0,4)==[0,1,2,3]
	motion.travel(0.1,Vector2(10,0),80.0)
	var phase: float = motion.elapsed
	motion.reset()
	for index in range(10): motion.travel(0.01,Vector2(1,0),80.0)
	ok = ok and is_equal_approx(phase,motion.elapsed)
	motion.travel(0.1,Vector2.ZERO,80.0)
	ok = ok and motion.clip=="idle"
	motion.sit(false)
	motion.travel(0.1,Vector2(20,0),80.0)
	ok = ok and motion.clip=="chair_idle"
	if ok: print("FounderMotionTest PASS")
	else: push_error("Eight directions, distance phase, collision idle or seat lock failed")
	quit(0 if ok else 1)
