extends Node2D
## Screen-space visual only: the owning CharacterBody2D controls movement.
signal action_finished(action: String)
const ART: String = "res://VISUAL_KIT/assets/characters/"
const DIRECTIONS: Array[String] = ["e", "se", "s", "sw", "w", "nw", "n", "ne"]
const ACTIONS: Array[String] = ["idle", "walk", "run", "attack", "hurt", "death", "interact"]
var current_action: String = "idle"
var current_direction: String = "s"
var _motion: String = "idle"
var _locked: bool = false
var _dead: bool = false
var _equipment: Dictionary = {}
var _style: String = "layered"
var _time: float = 0.0
var _interact_time: float = 0.0
var _equipment_frames: Dictionary = {}
var _equipment_atlases: Dictionary = {}
var _item_cache: Dictionary = {}
var _hero_frames: SpriteFrames
var _layered_frames: SpriteFrames
var _civilian_frames: Dictionary = {}
var _cape_frames: SpriteFrames
var _shoulder_sockets: Dictionary = {}
var _hood_image: Image
@onready var body: AnimatedSprite2D = $Body
@onready var armor: AnimatedSprite2D = $Armor
@onready var weapon: AnimatedSprite2D = $Weapon
@onready var cape: AnimatedSprite2D = $Cape
@onready var gesture: AnimationPlayer = $Gesture

func _ready() -> void:
	_hero_frames = _make_frames()
	body.sprite_frames = _hero_frames
	body.animation_finished.connect(_finished)
	gesture.animation_finished.connect(_gesture_finished)
	body.frame_changed.connect(_sync_equipment)
	_load_equipment("plate_cuirass")
	_load_equipment("leather_chest")
	_load_equipment("longsword")
	_load_equipment("battle_axe")
	for id: String in ["leather_hood", "leather_boots", "plate_greaves", "plate_gauntlets"]:
		_load_equipment(id)
	_cape_frames = _make_cape_frames()
	set_actor_style(_style)
	set_equipment(_equipment)
	_play()

func _make_frames() -> SpriteFrames:
	var frames: SpriteFrames = SpriteFrames.new()
	frames.remove_animation("default")
	for action: String in ACTIONS:
		for direction: String in DIRECTIONS:
			var animation: String = action + "_" + direction
			frames.add_animation(animation)
			frames.set_animation_loop(animation, action in ["idle", "walk", "run"])
			frames.set_animation_speed(animation, 4.0 if action == "idle" else 9.0)
			var source: String = "idle" if action == "interact" else action
			var folder: String = ART + "frames/" + source + "_" + direction + "/"
			# This source has exactly four isolated frames per action/direction.
			# Deterministic resource paths survive PCK .remap replacement; raw
			# filesystem enumeration can return only the remapped filenames.
			for index: int in range(4):
				frames.add_frame(animation, load(folder + str(index) + ".png"))
	return frames

func set_motion(velocity: Vector2, running: bool = false) -> void:
	if _dead: return
	_motion = "idle" if velocity.length_squared() < 0.01 else ("run" if running else "walk")
	if _locked: return
	if velocity.length_squared() >= 0.01:
		current_direction = DIRECTIONS[posmod(roundi(velocity.angle() / (PI / 4.0)), 8)]
	current_action = _motion
	_play()

func play_action(action: String) -> void:
	if not action in ACTIONS or _dead: return
	if _locked and action == "attack": return
	current_action = action
	_locked = action in ["attack", "hurt", "death", "interact"]
	_dead = action == "death"
	_interact_time = 0.0
	if is_node_ready():
		_reset_gesture()
		if action == "interact":
			gesture.play("interact")
			gesture.advance(0.0)
		body.stop()
		_play()

func reset() -> void:
	_dead = false
	_locked = false
	current_action = "idle"
	_motion = "idle"
	_interact_time = 0.0
	if is_node_ready():
		_reset_gesture()
		_play()

func set_actor_style(kind: String) -> void:
	_style = kind
	if not is_node_ready(): return
	var size: Vector2 = Vector2(0.4, 0.4)
	if kind == "layered":
		if _layered_frames == null: _layered_frames = _make_layered_body()
		body.sprite_frames = _layered_frames
		size = Vector2(0.65, 0.65)
	elif kind in ["villager", "child"]:
		if not _civilian_frames.has(kind): _civilian_frames[kind] = _make_civilian_frames(kind)
		body.sprite_frames = _civilian_frames[kind]
	else:
		body.sprite_frames = _hero_frames
	if kind == "child": size = Vector2(0.29, 0.29)
	if kind == "villager": size = Vector2(0.35, 0.35)
	body.scale = size
	body.position = Vector2.ZERO
	body.modulate = Color.WHITE
	$Shadow.scale = Vector2.ONE * (0.7 if kind == "child" else 1.0)
	_sync_equipment()
	_play()

func set_equipment(equipment: Dictionary) -> void:
	_equipment = equipment.duplicate()
	if not is_node_ready(): return
	armor.visible = not str(_equipment.get("armor", "")).is_empty()
	weapon.visible = not str(_equipment.get("weapon", "")).is_empty()
	cape.visible = not str(_equipment.get("cape", "")).is_empty()
	_sync_equipment()

func _play() -> void:
	if not is_node_ready(): return
	var next: StringName = StringName(current_action + "_" + current_direction)
	if body.animation != next or not body.is_playing(): body.play(next)
	_sync_equipment()

func _finished() -> void:
	if current_action == "interact": return
	if not _locked: return
	var completed: String = current_action
	if not _dead:
		_locked = false
		current_action = _motion
		_play()
	action_finished.emit(completed)

func _process(delta: float) -> void:
	_time += delta
	if current_action == "interact":
		_interact_time += delta
		# Manual advancement keeps equipment registration synchronized after
		# AnimationPlayer applies the editable scene-authored gesture tracks.
		gesture.advance(delta)
	_sync_equipment()

func _reset_gesture() -> void:
	gesture.stop()
	gesture.play("RESET")
	gesture.advance(0.0)
	gesture.stop()

func _gesture_finished(animation: StringName) -> void:
	if animation != &"interact" or current_action != "interact": return
	_locked = false
	current_action = _motion
	_play()
	action_finished.emit("interact")

func _load_equipment(id: String) -> void:
	_equipment_atlases[id] = load(ART + id + ".png")
	var entries: Dictionary = {}
	var section: String = "stance"
	for line: String in FileAccess.get_file_as_string(ART + id + ".txt").split("\n"):
		line = line.strip_edges()
		if line.begins_with("["): section = line.trim_prefix("[").trim_suffix("]")
		if line.begins_with("frame="):
			var parts: PackedStringArray = line.trim_prefix("frame=").split(",")
			if parts.size() >= 8:
				entries[section + "_" + parts[1] + "_" + parts[0]] = [Rect2(float(parts[2]), float(parts[3]), float(parts[4]), float(parts[5])), Vector2(float(parts[6]), float(parts[7]))]
	_equipment_frames[id] = entries

func _apply_item(sprite: AnimatedSprite2D, id: String, section: String) -> void:
	var entries: Dictionary = _equipment_frames.get(id, {})
	# Flare source order: SW,W,NW,N,NE,E,SE,S.
	var source_dirs: Array[String] = ["sw","w","nw","n","ne","e","se","s"]
	var d: int = source_dirs.find(current_direction)
	var frame_index: int = body.frame if _style == "layered" else body.frame % 4
	var key: String = section + "_" + str(d) + "_" + str(frame_index)
	if not entries.has(key): key = "stance_" + str(d) + "_" + str(body.frame % 4)
	if not entries.has(key): return
	var data: Array = entries[key]
	var cache_key: String = id + "_" + key
	if not _item_cache.has(cache_key):
		var texture: AtlasTexture = AtlasTexture.new()
		texture.atlas = _equipment_atlases[id]
		texture.region = data[0]
		texture.filter_clip = true
		var frames: SpriteFrames = SpriteFrames.new()
		frames.add_frame("default", texture)
		_item_cache[cache_key] = frames
	sprite.sprite_frames = _item_cache[cache_key]
	sprite.centered = false
	sprite.scale = body.scale * (1.0 if _style == "layered" else 1.65)
	var local_anchor: Vector2 = -Vector2(data[1]) * sprite.scale
	if _style != "layered": local_anchor.y -= 7.0 * body.scale.y / 0.4
	# Rotate the registration offset around the same foot pivot as the body.
	# Rotating each cropped sprite around its top-left would detach the gear.
	sprite.position = body.position + local_anchor.rotated(body.rotation)
	sprite.rotation = body.rotation

func _sync_equipment() -> void:
	if not is_node_ready() or body.sprite_frames == null: return
	var section: String = "stance"
	if current_action in ["walk", "run"]: section = "run"
	if current_action == "attack": section = "swing"
	if current_action == "death": section = "die"
	if current_action == "hurt": section = "hit"
	if armor.visible:
		_apply_item(armor, "leather_chest" if str(_equipment.get("armor")) == "pilgrim_coat" else "plate_cuirass", section)
		armor.modulate = Color.WHITE
	if weapon.visible: _apply_item(weapon, "battle_axe" if str(_equipment.get("weapon")) == "wood_axe" else "longsword", section)
	weapon.z_index = 0 if current_direction in ["n", "ne", "nw"] else 1
	if weapon.get_index() > body.get_index(): move_child(weapon, 1)
	cape.visible = not str(_equipment.get("cape", "")).is_empty() and not (current_action == "death" and body.frame >= 2)
	if cape.visible:
		cape.sprite_frames = _cape_frames
		cape.animation = StringName("cloth_" + current_direction)
		cape.frame = int(_time * 2.5) % 2
		var cloth_scale: float = body.scale.y * (0.22 / 0.65 if _style == "layered" else 0.22 / 0.4)
		cape.scale = Vector2.ONE * cloth_scale
		# Attach the cloth neckline, not its image centre, to the moving neck.
		# The atlas includes transparent padding and the rig's shoulders move
		# independently of its feet during running and swinging.
		cape.centered = false
		cape.offset = -Vector2(192, 48)
		var shoulder: Vector2 = _shoulder_socket(section) * body.scale if _style == "layered" else Vector2(0, -170) * body.scale
		cape.position = body.position + shoulder.rotated(body.rotation)
		cape.modulate = Color.WHITE
		cape.rotation = body.rotation
		# Cape already precedes Body in the scene. Keep front-view cloth at
		# z=0 so it cannot disappear underneath a z=0 ground/background.
		cape.z_index = 2 if current_direction in ["nw", "n", "ne"] else 0

func _shoulder_socket(section: String) -> Vector2:
	var source_dirs: Array[String] = ["sw","w","nw","n","ne","e","se","s"]
	var key: String = section + "_" + str(source_dirs.find(current_direction)) + "_" + str(body.frame)
	var entries: Dictionary = _equipment_frames["leather_hood"]
	if not entries.has(key):
		key = "stance_" + str(source_dirs.find(current_direction)) + "_" + str(body.frame % 4)
	if not _shoulder_sockets.has(key):
		if _hood_image == null: _hood_image = _equipment_atlases["leather_hood"].get_image()
		var data: Array = entries[key]
		var region: Rect2i = Rect2i(data[0])
		var left: int = region.size.x
		var right: int = 0
		var bottom: int = 0
		for y: int in range(region.size.y):
			for x: int in range(region.size.x):
				# Ignore faint atlas padding/shadow pixels: the opaque hood's
				# lower edge is the neck, whereas the full crop reaches the legs.
				if _hood_image.get_pixel(region.position.x + x, region.position.y + y).a > 0.5:
					left = mini(left, x)
					right = maxi(right, x + 1)
					bottom = maxi(bottom, y + 1)
		_shoulder_sockets[key] = Vector2((left + right) * 0.5, bottom) - Vector2(data[1])
	return _shoulder_sockets[key]

func _make_cape_frames() -> SpriteFrames:
	var frames: SpriteFrames = SpriteFrames.new()
	frames.remove_animation("default")
	for direction: String in DIRECTIONS:
		var name: String = "cloth_" + direction
		frames.add_animation(name)
		frames.set_animation_speed(name, 2.5)
		for index: int in range(2):
			frames.add_frame(name, load(ART + "cape/" + direction + "/" + str(index) + ".png"))
	return frames

func _make_layered_body() -> SpriteFrames:
	var frames: SpriteFrames = SpriteFrames.new()
	frames.remove_animation("default")
	var source_dirs: Array[String] = ["sw","w","nw","n","ne","e","se","s"]
	var images: Dictionary = {}
	for id: String in ["leather_hood", "leather_boots", "plate_greaves", "plate_gauntlets", "leather_chest"]:
		var source_texture: Texture2D = _equipment_atlases[id]
		images[id] = source_texture.get_image()
	for action: String in ACTIONS:
		var section: String = "stance"
		if action in ["walk", "run"]: section = "run"
		if action == "attack": section = "swing"
		if action == "hurt": section = "hit"
		if action == "death": section = "die"
		for direction: String in DIRECTIONS:
			var name: String = action + "_" + direction
			frames.add_animation(name)
			frames.set_animation_speed(name, 4.0 if action == "idle" else (13.0 if action == "run" else 9.0))
			frames.set_animation_loop(name, action in ["idle", "walk", "run"])
			var frame_count: int = 8 if action in ["walk", "run"] else (6 if action == "death" else (2 if action == "hurt" else 4))
			for index: int in range(frame_count):
				var canvas: Image = Image.create(384, 384, false, Image.FORMAT_RGBA8)
				for id: String in ["leather_boots", "plate_greaves", "plate_gauntlets", "leather_chest", "leather_hood"]:
					var entries: Dictionary = _equipment_frames[id]
					var key: String = section + "_" + str(source_dirs.find(direction)) + "_" + str(index)
					if not entries.has(key): key = "stance_" + str(source_dirs.find(direction)) + "_" + str(index)
					if not entries.has(key): continue
					var data: Array = entries[key]
					var rect: Rect2 = data[0]
					var pivot: Vector2 = data[1]
					canvas.blend_rect(images[id], Rect2i(rect), Vector2i(192,320) - Vector2i(pivot))
				frames.add_frame(name, ImageTexture.create_from_image(canvas))
	return frames

func _make_civilian_frames(kind: String) -> SpriteFrames:
	var frames: SpriteFrames = SpriteFrames.new()
	frames.remove_animation("default")
	for action: String in ACTIONS:
		for direction: String in DIRECTIONS:
			var name: String = action + "_" + direction
			frames.add_animation(name)
			frames.set_animation_loop(name, action in ["idle", "walk", "run"])
			frames.set_animation_speed(name, 6.0 if action == "run" else 3.5)
			var count: int = 2 if action in ["walk", "run"] else 1
			for index: int in range(count):
				frames.add_frame(name, load(ART + kind + "/" + direction + "/" + str(index) + ".png"))
	return frames
