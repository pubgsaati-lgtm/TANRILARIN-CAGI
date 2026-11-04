extends RefCounted
## Shared, transient visual state. Does not modify save data or NPC identities.
const DIRECTORY := "res://assets/characters/founder_mixamo/"
static var manifest: Dictionary = {}
static var textures: Dictionary = {}
const STUDIO=preload("res://scripts/visual/ActionStudioRuntime.gd")
var action_key := "idle"
var selected_variant: Dictionary = {}
var variant_signature := ""
var selection_seed := -1
var clip := "idle"
var elapsed := 0.0
var walk_elapsed := 0.0
var sitting := false
var floor_seat := false
var reaction := ""

static func clip_info(key: String) -> Dictionary:
	return STUDIO.info("founder").get(key,{})
static func texture(key: String) -> Texture2D:
	if textures.has(key): return textures[key]
	var info := clip_info(key)
	if info.is_empty(): return null
	var path: String = DIRECTORY+str(info.file)
	var result: Texture2D
	# Development launches can retain an older imported sheet after regeneration.
	# Read source PNGs when present; exported builds use Godot's imported resource.
	if FileAccess.file_exists(path):
		var image := Image.new()
		if image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK:
			result = ImageTexture.create_from_image(image)
	elif ResourceLoader.exists(path): result = load(path)
	textures[key] = result
	return result

func reset() -> void:
	reaction=""
	sitting = false
	floor_seat = false
	walk_elapsed = 0.0
	play("idle")
	walk_elapsed = 0.0
	elapsed = 0.0

static func direction(movement: Vector2, previous: int = 0) -> int:
	if movement.length_squared()<0.000001: return previous
	# Cardinal row IDs remain compatible with existing seats and prayer poses.
	var octant: int = posmod(roundi(movement.angle()/(PI/4)),8)
	return [2,4,0,5,1,7,3,6][octant]

func travel(delta: float, displacement: Vector2, stride: float) -> void:
	if sitting or locked():
		step(delta,false)
		return
	if displacement.length()<0.001:
		step(delta,false)
		return
	reaction=""
	play("walk")
	# Match foot cadence to distance without accelerating vertical directions.
	var screen_stride: float = preload("res://scripts/visual/CharacterGait.gd").stride(clip,displacement,stride/29.59)
	elapsed += (displacement.length()/maxf(1.0,screen_stride)*float(clip_info(clip).duration))*preload("res://scripts/visual/CharacterGait.gd").animation_multiplier()

func play(key: String) -> void:
	var signature: String = str("founder")+key+JSON.stringify(STUDIO.variants("founder",key))
	var changed: bool = signature!=variant_signature
	if changed:
		variant_signature=signature
		selected_variant=STUDIO.select_variant("founder",key,selection_seed)
	action_key=key
	key=str(selected_variant.clip) if not selected_variant.is_empty() else STUDIO.resolve("founder",key)
	if clip==key and not changed: return
	if clip=="walk": walk_elapsed=elapsed
	clip = key
	elapsed = walk_elapsed if key=="walk" else 0.0
func locked() -> bool:
	return clip in ["sit_down","stand_up"]

func sit(on_floor: bool) -> void:
	reaction=""
	sitting = true
	floor_seat = on_floor
	play("floor_idle" if on_floor else "chair_idle")

func stand() -> void:
	reaction=""
	sitting = false
	play("idle")

func react(key: String) -> void:
	if key!="drink": return
	var wanted: String=("floor_drink" if floor_seat else "chair_drink") if sitting else "drink"
	if STUDIO.available("founder",wanted): reaction=wanted; play(wanted); elapsed=0

func step(delta: float, walking: bool, talking: bool = false, reading: bool = false) -> void:
	elapsed += (maxf(0,delta))*preload("res://scripts/visual/CharacterGait.gd").animation_multiplier()
	if not reaction.is_empty():
		if not walking and not talking and elapsed<STUDIO.variant_duration(selected_variant,clip_info(clip)): return
		reaction=""
	if locked():
		if elapsed<STUDIO.variant_duration(selected_variant,clip_info(clip)): return
		if clip=="sit_down": play("chair_idle")
		else:
			sitting = false
			play("idle")
	if reading and not walking and not talking:
		var reading_pose := (("floor_read" if floor_seat else "chair_read") if sitting else "read")
		if STUDIO.available("founder",reading_pose):
			play(reading_pose); return
	if sitting: play(("floor_talk" if talking else "floor_idle") if floor_seat else ("chair_talk_alt" if talking else "chair_idle"))
	else: play("walk" if walking else ("talk_calm" if talking else "idle"))

func frame_index() -> int:
	if not selected_variant.is_empty(): return STUDIO.variant_frame(selected_variant,clip_info(clip),elapsed)
	var info := clip_info(clip)
	var count: int = int(info.get("frames",1))
	var duration: float = maxf(0.01,float(info.get("duration",1)))
	var progress: float = fposmod(elapsed,duration)/duration if info.get("loop",true) else clampf(elapsed/duration,0,0.9999)
	return mini(count-1,int(progress*count))

func anchor(direction: int) -> Vector2:
	var info := clip_info(clip)
	var points: Dictionary = info.anchors[clampi(direction,0,7)][frame_index()]
	var foot := Vector2(float(points.feet[0]),float(points.feet[1]))
	var hip := Vector2(float(points.hips[0]),float(points.hips[1]))
	var amount: float = 1.0 if sitting else 0.0
	if clip=="sit_down": amount = clampf(elapsed/float(info.duration),0,1)
	elif clip=="stand_up": amount = 1.0-clampf(elapsed/float(info.duration),0,1)
	return foot.lerp(hip,amount)

func apply(sprite: Sprite2D, direction: int) -> void:
	sprite.texture = texture(clip)
	sprite.hframes = int(clip_info(clip).frames)
	sprite.vframes = 8
	sprite.frame = clampi(direction,0,7)*sprite.hframes+frame_index()
	sprite.offset = Vector2(64,64)-anchor(direction)
	sprite.scale = Vector2.ONE*0.65
	STUDIO.apply_sprite(sprite,"founder",action_key,direction,frame_index(),anchor(direction))

func paint(canvas: CanvasItem, at: Vector2, direction: int, size: float = 96) -> void:
	var frame := Rect2(Vector2(frame_index()*128,clampi(direction,0,7)*128),Vector2(128,128))
	STUDIO.paint(canvas,"founder",action_key,direction,frame_index(),anchor(direction),at,size/128.0,false)
	canvas.draw_texture_rect_region(texture(clip),Rect2(at-anchor(direction)*(size/128.0),Vector2.ONE*size),frame)
	STUDIO.paint(canvas,"founder",action_key,direction,frame_index(),anchor(direction),at,size/128.0,true)
