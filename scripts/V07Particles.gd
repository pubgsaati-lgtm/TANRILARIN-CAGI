extends Node2D
## V0.7 short-lived pixel blood and ritual particles, no external sprite dependencies.
var particles: Array[Dictionary] = []
var motion_time: float = 0.0

func emit_blood(origin: Vector2, quantity: int = 9) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(origin.x*37.0+origin.y*41.0)+int(motion_time*811.0)
	for i in range(clampi(quantity,1,22)):
		var velocity: Vector2 = Vector2(rng.randf_range(-42,42),rng.randf_range(-35,16))
		particles.append({"p":origin,"v":velocity,"life":rng.randf_range(0.6,1.6),"max":1.6,"blood":true})
	queue_redraw()

func emit_spell(origin: Vector2, quantity: int = 25) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(origin.x*23.0+origin.y*29.0)+int(motion_time*399.0)
	for i in range(quantity):
		var angle: float = TAU*float(i)/float(quantity)
		particles.append({"p":origin,"v":Vector2(cos(angle),sin(angle))*rng.randf_range(20,65),
			"life":1.2,"max":1.2,"blood":false})
	queue_redraw()

func _process(delta: float) -> void:
	if particles.is_empty():
		return
	motion_time += delta
	for i in range(particles.size()-1,-1,-1):
		var item: Dictionary = particles[i]
		item["life"] = float(item["life"])-delta
		if float(item["life"]) <= 0.0:
			particles.remove_at(i)
			continue
		var p: Vector2 = item["p"]
		var velocity: Vector2 = item["v"]
		item["p"] = p+velocity*delta
		item["v"] = velocity*maxf(0.0,1.0-delta*1.6)
	queue_redraw()

func _draw() -> void:
	for item in particles:
		var amount: float = clampf(float(item["life"])/float(item["max"]),0.0,1.0)
		var color: Color = Color(0.64,0.08,0.11,amount) if bool(item["blood"]) else Color(0.68,0.32,0.95,amount)
		var p: Vector2 = item["p"]
		draw_rect(Rect2(p,Vector2(4.0,3.0)),color)
