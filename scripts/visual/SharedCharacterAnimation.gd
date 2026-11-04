extends RefCounted
## Shared motion semantics; original NPC identities and save dictionaries remain intact.
const ROOT := "res://assets/characters/"
static var manifests: Dictionary = {}
static var textures: Dictionary = {}
static var actors: Dictionary = {}
static var actors_next := 0
const STUDIO=preload("res://scripts/visual/ActionStudioRuntime.gd")
var action_key := "idle"
var selected_variant: Dictionary = {}
var variant_signature := ""
var selection_seed := -1
var requested_action := ""
var floor_seated := false
var actor := "elder"
var clip := "idle"
var elapsed := 0.0
var facing := 0
var seated := false
var reaction := ""
static func actor_for(profile: Dictionary) -> String:
	if actors.is_empty() or Time.get_ticks_msec()>=actors_next:
		actors_next=Time.get_ticks_msec()+2000
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(ROOT+"shared_library/catalog.json"))
		if parsed is Dictionary: actors=parsed.get("actors",{})
	var explicit: String = str(profile.get("animation_actor",""))
	if actors.has(explicit): return explicit
	var uid: String = str(profile.get("uid",""))
	for model in actors:
		if not uid.is_empty() and uid in actors[model].get("npc_uids",[]): return model
	if profile.get("appearance","")=="young_bearded_player": return "founder"
	var category: String = "elder" if int(profile.get("age",30))>=60 else ("visitor" if profile.get("visitor",false) or profile.get("is_visitor",false) or profile.get("status","")=="visiting" else "villager")
	var pool: Array = []
	for model in actors:
		if actors[model].get("category","")==category and str(actors[model].get("gender","male")) in [str(profile.get("gender","male")),"any"] and not info(model,"idle").is_empty(): pool.append(model)
	if not pool.is_empty(): return str(pool[posmod(hash(uid),pool.size())])
	if int(profile.get("age",30))>=60 and str(profile.get("gender","male"))=="male": return "elder"
	return ""
static func info(model: String, key: String) -> Dictionary:
	return STUDIO.info(model).get(key,{})
static func texture(model: String, key: String) -> Texture2D:
	var id := model+":"+key
	if textures.has(id): return textures[id]
	var data := info(model,key)
	if data.is_empty(): return null
	var path := ROOT+model+"_mixamo/"+str(data.file)
	var result: Texture2D
	if FileAccess.file_exists(path):
		var image := Image.new()
		if image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK: result=ImageTexture.create_from_image(image)
	elif ResourceLoader.exists(path): result=load(path)
	textures[id]=result
	return result
static func choose(profile: Dictionary, walking: bool, talking: bool) -> String:
	var statuses: Dictionary = profile.get("life_statuses",{})
	if walking:
		if statuses.has("wound") or statuses.has("disability"): return "injured_walk"
		if statuses.has("grief"): return "sad_walk"
		return "elder_walk" if int(profile.get("age",30))>=60 else "walk"
	if talking: return "yell" if int(profile.get("anger",0))>=70 else "talk_calm"
	return "elder_idle" if int(profile.get("age",30))>=60 else "idle"
func play(key: String) -> void:
	var signature: String = str(actor)+key+JSON.stringify(STUDIO.variants(actor,key))
	var changed: bool = signature!=variant_signature
	if changed:
		variant_signature=signature
		selected_variant=STUDIO.select_variant(actor,key,selection_seed)
	action_key=key
	key=str(selected_variant.clip) if not selected_variant.is_empty() else STUDIO.resolve(actor,key)
	if info(actor,key).is_empty(): key="idle"
	if clip!=key or changed: clip=key; elapsed=0
func react(key: String) -> void:
	if key=="drink" and seated: key="floor_drink" if floor_seated else "chair_drink"
	if key in ["drink","floor_drink","chair_drink","give"] and STUDIO.available(actor,key):
		reaction=key; play(key); elapsed=0; return
	if seated:
		if key=="nod": key="floor_nod" if floor_seated else "chair_nod"
		elif key not in ["floor_nod","chair_nod"]: return
	if key in ["shove","disappointed","injured_turn","drunk_turn","nod","floor_nod","chair_nod","clap"] and not info(actor,key).is_empty():
		reaction=key; play(key); elapsed=0
static func social_pose(key: String, sitting: bool, on_floor: bool) -> String:
	return (("floor_" if on_floor else "chair_")+key) if sitting else key
func update(profile: Dictionary, delta: float, movement: Vector2, talking: bool, sitting: bool=false, floor_seat: bool=false, listening: bool=false) -> void:
	var posture_changed: bool = seated!=sitting
	seated=sitting
	floor_seated=floor_seat
	facing=preload("res://scripts/visual/FounderAnimation.gd").direction(movement,facing)
	var walking: bool = movement.length()>0.01
	if walking or posture_changed: reaction=""
	if not reaction.is_empty():
		elapsed+= (maxf(0,delta))*preload("res://scripts/visual/CharacterGait.gd").animation_multiplier()
		if elapsed<STUDIO.variant_duration(selected_variant,info(actor,clip)): return
		reaction=""
	var wanted: String = (("floor_talk" if talking else "floor_idle") if floor_seat else ("chair_talk_alt" if talking else "chair_idle")) if sitting else choose(profile,walking,talking)
	if listening and not walking and not talking:
		var listening_pose := social_pose("listen",sitting,floor_seat)
		if STUDIO.available(actor,listening_pose): wanted=listening_pose
	if not requested_action.is_empty() and STUDIO.available(actor,requested_action): wanted=requested_action
	play(wanted)
	elapsed += (movement.length()/preload("res://scripts/visual/CharacterGait.gd").stride(clip,movement)*float(info(actor,clip).get("duration",1)) if walking and not sitting else maxf(0,delta))*preload("res://scripts/visual/CharacterGait.gd").animation_multiplier()
func frame_index() -> int:
	if not selected_variant.is_empty(): return STUDIO.variant_frame(selected_variant,info(actor,clip),elapsed)
	var data := info(actor,clip)
	var duration := maxf(0.01,float(data.get("duration",1)))
	var progress := fposmod(elapsed,duration)/duration if data.get("loop",true) else clampf(elapsed/duration,0,0.9999)
	if clip=="kneel_pray":
		# Keep natural hand speed, then hold the prayer pose before repeating.
		var moving_time := minf(4.0,duration)
		var phase := fposmod(elapsed,duration)
		var halfway := moving_time*0.5
		var hold := duration-moving_time
		progress=(phase if phase<halfway else (halfway if phase<halfway+hold else phase-hold))/moving_time
	return mini(int(data.get("frames",1))-1,int(progress*int(data.get("frames",1))))
func anchor() -> Vector2:
	var data := info(actor,clip)
	if data.is_empty(): return Vector2(64,112)
	var points: Dictionary = data.anchors[clampi(facing,0,7)][frame_index()]
	var at: Array = points.hips if seated else points.feet
	return Vector2(float(at[0]),float(at[1]))
func apply(sprite: Sprite2D) -> void:
	var tex := texture(actor,clip)
	if tex==null: return
	sprite.texture=tex
	sprite.hframes=int(info(actor,clip).frames)
	sprite.vframes=8
	sprite.frame=facing*sprite.hframes+frame_index()
	sprite.offset=Vector2(64,64)-anchor()
	sprite.scale=Vector2.ONE*0.65
	STUDIO.apply_sprite(sprite,actor,action_key,facing,frame_index(),anchor())
func paint(canvas: CanvasItem, at: Vector2, size: float=83.2) -> void:
	var tex := texture(actor,clip)
	if tex==null: return
	STUDIO.paint(canvas,actor,action_key,facing,frame_index(),anchor(),at,size/128.0,false)
	canvas.draw_texture_rect_region(tex,Rect2(at-anchor()*size/128.0,Vector2.ONE*size),Rect2(Vector2(frame_index()*128,facing*128),Vector2(128,128)))
	STUDIO.paint(canvas,actor,action_key,facing,frame_index(),anchor(),at,size/128.0,true)
