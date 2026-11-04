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
	if person!=null and not preload("res://scripts/visual/SharedCharacterAnimation.gd").actor_for(person.data).is_empty(): return
	if person!=null and action in ["woodcutting","production"]:
		if person.get("work_cycle_active")==true or person.get("walking")==true or person.get("move_mode")!="work": return
	var facing: int = int(person.get("facing")) if person!=null else 0
	z_index = -1 if facing==3 else 1
	paint(self,Vector2.ZERO,action,elapsed,facing,str(person.data.get("job","")) if person!=null else "")

static func work_tool(job: String, time: float, facing: int) -> Dictionary:
	var kind: String = {"Oduncu":"axe","Çiftçi":"hoe","Demirci":"hammer","Marangoz":"hammer","Madenci":"pick","Balıkçı":"rod","Avcı":"bow"}.get(job,"")
	if kind.is_empty(): return {}
	var side := -1.0 if facing==1 else 1.0
	var stroke := sin(time*5.0)
	var angle := (0.35+stroke*0.65)*side
	if kind=="hoe": angle = (0.9+stroke*0.25)*side
	elif kind in ["rod","bow"]: angle = (0.25+stroke*0.05)*side
	return {"kind":kind,"grip":Vector2(9*side,-24),"angle":angle,"side":side}

static func paint(canvas: CanvasItem, origin: Vector2, kind: String, time: float, facing: int = 0, job: String = "") -> void:
	# The actor renderer paints a complete prayer pose; no duplicate arms.
	if kind in ["prayer","worship","sermon"]: return
	if kind in ["woodcutting","production"]:
		var profession := "Oduncu" if kind=="woodcutting" and job.is_empty() else job
		preload("res://scripts/HeldWorkTool.gd").paint(canvas,origin,work_tool(profession,time,facing))
		return
	var hand := pose(kind,time)
	var side := -1.0 if facing==1 else 1.0
	hand.x *= side
	canvas.draw_line(origin+Vector2(0,-22),origin+hand,Color("d3ab83"),3)
	if kind in ["prayer","worship","grave"]:
		canvas.draw_line(origin+Vector2(0,-22),origin+Vector2(-hand.x,hand.y),Color("d3ab83"),3)

static func prayer_posture(_time: float) -> Dictionary:
	return {"scale":Vector2.ONE,"kneeling":true}

static func paint_prayer(canvas: CanvasItem, at: Vector2, profile: Dictionary, skin: int, time: float, actor_scale: float = 1.0) -> void:
	var library=preload("res://scripts/visual/SharedCharacterAnimation.gd")
	var model: String = library.actor_for(profile)
	if not model.is_empty() and library.STUDIO.available(model,"kneel_pray"):
		var animation=library.new()
		animation.actor=model
		animation.selection_seed=absi(hash(str(profile.get("uid",skin))))
		animation.play("kneel_pray")
		animation.elapsed=time
		animation.facing=3
		# Prayer mats are ground anchors, unlike elevated chairs.
		animation.seated=false
		animation.paint(canvas,at,96.0*actor_scale)
		return
	canvas.draw_set_transform(at,0,Vector2.ONE*actor_scale)
	preload("res://scripts/CharacterVisual.gd").paint(canvas,Vector2.ZERO,profile,skin,3,0,1.0)
	canvas.draw_set_transform(Vector2.ZERO)
