extends Node2D

var person
var action := ""
var elapsed := 0.0
var remaining := 0.0

func play(kind: String, seconds: float = 4) -> void:
	action = kind
	remaining = seconds
	elapsed = 0

static func pose(kind: String, time: float) -> Vector2:
	var wave := sin(time*4)
	match kind:
		"prayer": return Vector2(9+wave*2,-29+cos(time*3)*3)
		"worship": return Vector2(12+wave*4,-18+sin(time*2)*9)
		"sermon": return Vector2(18+wave*7,-28+cos(time*4)*7)
		"grave": return Vector2(8+wave*2,-9+sin(time*3)*3)
		"woodcutting": return Vector2(18+sin(time*6)*12,-24+cos(time*6)*17)
		"production": return Vector2(14+wave*8,-16+cos(time*8)*5)
	return Vector2.ZERO

func _process(delta: float) -> void:
	if person!=null and person.get("simulation_paused")==true: return
	elapsed += delta
	remaining = maxf(0,remaining-delta)
	if remaining<=0:
		action = ""
		if person!=null and person.get("walking")==false:
			if person.get("move_mode")=="work": action = "woodcutting" if person.data.get("job","")=="Oduncu" else "production"
			elif person.get("move_mode")=="life_funeral": action = "grave"
	queue_redraw()

func _draw() -> void:
	if action.is_empty(): return
	if person!=null and person.get("work_cycle_active")==true and action in ["woodcutting","production"]: return
	var facing: int = int(person.get("facing")) if person!=null else 0
	z_index = -1 if facing==3 else 1
	paint(self,Vector2.ZERO,action,elapsed,facing)

static func paint(canvas: CanvasItem, origin: Vector2, kind: String, time: float, facing: int = 0) -> void:
	var hand := pose(kind,time)
	var side := -1.0 if facing==1 else 1.0
	hand.x *= side
	canvas.draw_line(origin+Vector2(0,-22),origin+hand,Color("d3ab83"),3)
	if kind in ["prayer","worship","grave"]:
		canvas.draw_line(origin+Vector2(0,-22),origin+Vector2(-hand.x,hand.y),Color("d3ab83"),3)
	if kind=="woodcutting":
		canvas.draw_line(origin+hand,origin+hand+Vector2(8*side,-20),Color("976844"),3)
		canvas.draw_line(origin+hand+Vector2(4*side,-19),origin+hand+Vector2(14*side,-14),Color("b7bfc1"),5)
	if kind=="production":
		canvas.draw_rect(Rect2(origin+Vector2(5,-7),Vector2(25,7)),Color("926b42"))
		canvas.draw_line(origin+hand,origin+hand+Vector2(0,-10),Color("aab2ad"),4)
