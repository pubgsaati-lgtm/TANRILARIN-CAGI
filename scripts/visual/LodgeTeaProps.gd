extends RefCounted
const ART=preload("res://scripts/visual/ActionStudioRuntime.gd")
const ANIM=preload("res://scripts/visual/SharedCharacterAnimation.gd")
const GLASS="res://assets/packs/lodge-tea/tea_glass_full.png"
const TRAY="res://assets/packs/lodge-tea/copper_tray_draft.png"
static func carrying(job: Dictionary) -> bool:
	return job.get("kind","")=="tea" and job.get("applied",false) and int(job.get("stage",0))>0
static func portions(job: Dictionary) -> int:
	var count=0
	for stage in job.get("stages",[]):
		if stage.type=="serve" and not stage.get("done",false): count+=1
	return count
static func placement(home, at: Vector2) -> Vector2:
	var best=at+Vector2(20,5)
	var distance=100.0
	for item in home.furniture:
		var name=str(item.get("asset",item.get("path","")))+str(item.get("name",""))
		if not (int(item.get("type",-1))==3 or "stool" in name or "table" in name or "tabure" in name or "sehpa" in name): continue
		if item.get("seatable",false) or item.get("behavior","")=="seat": continue
		var rect: Rect2=home._item_rect(item)
		var point=rect.position+rect.size*Vector2(0.5,0.28)
		if point.distance_to(at)<distance:
			var occupied=false
			for cup in home.life.lodge.room().cups.values():
				if Vector2(cup.x,cup.y).distance_to(point)<18: occupied=true
			if not occupied: best=point; distance=point.distance_to(at)
	return best
static func glass(canvas: CanvasItem, bottom: Vector2, height: float=23.0) -> void:
	var texture=ART.texture(GLASS)
	if texture!=null: canvas.draw_texture_rect(texture,Rect2(bottom-Vector2(height*0.52,height),Vector2(height*1.04,height)),false)
static func draw_cups(home) -> void:
	if home.life==null or not home.life.lodge.is_lodge(): return
	for cup in home.life.lodge.room().cups.values(): glass(home,Vector2(cup.x,cup.y))
static func draw_worker(home, id: int, at: Vector2) -> void:
	if not home.life.lodge.is_lodge(): return
	var job: Dictionary=home.life.lodge.room().job
	if not carrying(job) or int(job.get("npc",-1))!=id: return
	var animation=home.guest_animations.get(str(id))
	var point=at+Vector2(0,-43)
	if animation!=null:
		var info: Dictionary=ANIM.info(animation.actor,animation.clip)
		var anchors: Dictionary=info.get("anchors",[])[clampi(animation.facing,0,7)][animation.frame_index()] if info.has("anchors") else {}
		# Older walking atlases have feet/hips only. Use the matching carry pose's hands.
		if not anchors.has("left_hand"):
			var carry: Dictionary=ANIM.info(animation.actor,"carry_idle")
			if carry.has("anchors"): anchors=carry.anchors[clampi(animation.facing,0,7)][0]
		if anchors.has("left_hand") and anchors.has("right_hand"):
			var left: Array=anchors.left_hand
			var right: Array=anchors.right_hand
			point=at+(Vector2((left[0]+right[0])*0.5,(left[1]+right[1])*0.5)-animation.anchor())*0.65*home.INTERIOR_ACTOR_SCALE
	# Keep the tray below the face even when an older atlas has no hand anchors.
	point.y=at.y+clampf(point.y-at.y,-38.0*home.INTERIOR_ACTOR_SCALE,-25.0*home.INTERIOR_ACTOR_SCALE)
	var texture=ART.texture(TRAY)
	if texture!=null:
		# Clip the source illustration to the tray silhouette, excluding its exterior glow.
		var points=PackedVector2Array()
		var uv=PackedVector2Array()
		for n in range(64):
			var angle=TAU*n/64.0
			var unit=Vector2(cos(angle),sin(angle))
			points.append(point+unit*Vector2(23,9))
			uv.append((Vector2(768,508)+unit*Vector2(509,221))/Vector2(1536,1024))
		home.draw_polygon(points,PackedColorArray([Color.WHITE]),uv,texture)
	var count=mini(6,portions(job))
	for n in range(count): glass(home,point+Vector2(-13+(n%3)*13,-1+floori(n/3.0)*6),10)
