extends RefCounted
## Project visual settings; never stored in player saves. Source PNG and preview use 128px cells.
static var settings_path := "res://content/living/action_studio.json"
static var next_read := 0
static var cached: Dictionary={"schema_version":1,"actors":{},"rooms":{}}
static var textures: Dictionary={}
static var manifests: Dictionary={}
static var manifest_stamps: Dictionary={}
static var manifest_next: Dictionary={}
static func data() -> Dictionary:
	if Time.get_ticks_msec()<next_read: return cached
	next_read=Time.get_ticks_msec()+1000
	if not FileAccess.file_exists(settings_path): return cached
	var file=FileAccess.open(settings_path,FileAccess.READ)
	if file==null or file.get_length()>2400000: return cached
	var parsed=JSON.parse_string(file.get_as_text())
	if parsed is Dictionary and parsed.get("schema_version")==1 and parsed.get("actors") is Dictionary and parsed.get("rooms") is Dictionary: cached=parsed
	return cached
static func info(actor: String) -> Dictionary:
	if not actor.is_valid_identifier(): return {}
	if Time.get_ticks_msec()<int(manifest_next.get(actor,0)): return manifests.get(actor,{})
	manifest_next[actor]=Time.get_ticks_msec()+1000
	var path="res://assets/characters/"+actor+"_mixamo/manifest.json"
	if not FileAccess.file_exists(path): return {}
	var stamp: int = FileAccess.get_modified_time(path)
	if not manifests.has(actor) or manifest_stamps.get(actor,-1)!=stamp:
		var parsed=JSON.parse_string(FileAccess.get_file_as_string(path))
		manifests[actor]=parsed.get("clips",{}) if parsed is Dictionary else {}
		manifest_stamps[actor]=stamp
	return manifests.get(actor,{})
static func profile(actor: String) -> Dictionary:
	var value=data().actors.get(actor,{})
	return value if value is Dictionary else {}
static func variants(actor: String, action: String) -> Array:
	var all = profile(actor).get("variants",{})
	if not all is Dictionary: return []
	var list = all.get(action,[])
	if not list is Array: return []
	return list.filter(func(v): return v is Dictionary and v.get("clip") is String and info(actor).has(v.clip))
static func select_variant(actor: String, action: String, seed_value: int = -1) -> Dictionary:
	var list := variants(actor,action)
	if list.is_empty(): return {}
	if seed_value>=0: return list[posmod(seed_value,list.size())].duplicate(true)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return list[rng.randi_range(0,list.size()-1)].duplicate(true)
static func variant_duration(spec: Dictionary, clip_data: Dictionary) -> float:
	if float(spec.get("duration",0))>0: return clampf(float(spec.duration),0.01,3600)
	return float(clip_data.get("duration",1))/clampf(float(spec.get("speed",1)),0.1,4)
static func variant_frame(spec: Dictionary, clip_data: Dictionary, elapsed: float) -> int:
	var count: int = maxi(1,int(clip_data.get("frames",1)))
	var cycle: float = maxf(0.01,float(clip_data.get("duration",1)))
	var time: float = maxf(0,elapsed)*clampf(float(spec.get("speed",1)),0.1,4)
	var progress: float = fposmod(time,cycle)/cycle if spec.get("mode","loop")=="loop" else clampf(time/cycle,0,0.99999)
	return mini(count-1,int(progress*count))
static func resolve(actor: String, action: String) -> String:
	var list := variants(actor,action)
	if not list.is_empty(): return str(list[0].clip)
	var bindings=profile(actor).get("bindings",{})
	var candidate=bindings.get(action,action) if bindings is Dictionary else action
	return str(candidate) if info(actor).has(candidate) else str({"tea_pickup":"pickup","tea_carry":"carry_walk","tea_serve":"give","elder_walk":"walk","elder_idle":"idle","injured_walk":"walk","sad_walk":"walk"}.get(action,action))
static func available(actor: String, action: String) -> bool:
	return info(actor).has(resolve(actor,action))
static func prop(actor: String, action: String) -> Dictionary:
	var props=profile(actor).get("props",{})
	var fallback: String = str({"tea_pickup":"pickup","tea_carry":"carry_walk","tea_serve":"give"}.get(action,action))
	var value=props.get(action,props.get(fallback,{}) if variants(actor,action).is_empty() else {}) if props is Dictionary else {}
	if not value is Dictionary or not value.get("asset") is String or not value.get("anchors") is Dictionary: return {}
	if not value.asset.begins_with("res://assets/") or not value.asset.ends_with(".png") or ".." in value.asset: return {}
	for key in ["width","height","angle"]:
		if not (value.get(key) is int or value.get(key) is float) or not is_finite(float(value[key])): return {}
	if float(value.width)<=0 or float(value.height)<=0 or float(value.width)>256 or float(value.height)>256: return {}
	return value
static func hand(spec: Dictionary, direction: int, frame: int) -> Vector2:
	var frames=spec.get("anchors",{}).get(str(direction),{})
	if not frames is Dictionary or frames.is_empty(): return Vector2.INF
	var indices: Array[int]=[]
	for key in frames:
		var point=frames[key]
		if not str(key).is_valid_int() or str(int(key))!=str(key) or not point is Array or point.size()!=2: continue
		if not (point[0] is int or point[0] is float) or not (point[1] is int or point[1] is float): continue
		if not is_finite(float(point[0])) or not is_finite(float(point[1])): continue
		indices.append(int(key))
	if indices.is_empty(): return Vector2.INF
	indices.sort()
	var lower: int=indices[0]
	var upper: int=indices[-1]
	for index in indices:
		if index<=frame: lower=index
		if index>=frame: upper=index; break
	var a: Array=frames[str(lower)]
	var b: Array=frames[str(upper)]
	return Vector2(a[0],a[1]).lerp(Vector2(b[0],b[1]),0.0 if lower==upper else clampf(float(frame-lower)/float(upper-lower),0,1))
static func texture(path: String) -> Texture2D:
	if textures.has(path): return textures[path]
	var result: Texture2D
	if FileAccess.file_exists(path):
		var image=Image.new()
		if image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK: result=ImageTexture.create_from_image(image)
	elif ResourceLoader.exists(path): result=load(path)
	textures[path]=result
	return result
static func apply_sprite(sprite: Sprite2D, actor: String, action: String, direction: int, frame: int, origin: Vector2) -> void:
	var spec=prop(actor,action)
	var at=hand(spec,direction,frame)
	var node=sprite.get_node_or_null("StudioHeldProp")
	if spec.is_empty() or at==Vector2.INF:
		if node!=null: node.hide()
		return
	var tex=texture(spec.asset)
	if tex==null:
		if node!=null: node.hide()
		return
	if node==null: node=Sprite2D.new(); node.name="StudioHeldProp"; sprite.add_child(node)
	node.show(); node.texture=tex
	node.position=at-origin
	node.scale=Vector2(float(spec.width),float(spec.height))/tex.get_size()
	node.rotation=deg_to_rad(float(spec.angle))
	node.show_behind_parent=not bool(spec.get("front",true))
static func paint(canvas: CanvasItem, actor: String, action: String, direction: int, frame: int, origin: Vector2, at: Vector2, scale: float, front: bool) -> void:
	var spec=prop(actor,action)
	if spec.is_empty() or bool(spec.get("front",true))!=front: return
	var point=hand(spec,direction,frame)
	if point==Vector2.INF: return
	var tex=texture(spec.asset)
	if tex==null: return
	var corners=PackedVector2Array()
	for uv in [Vector2(-0.5,-0.5),Vector2(0.5,-0.5),Vector2(0.5,0.5),Vector2(-0.5,0.5)]:
		corners.append(at+(point-origin+(uv*Vector2(spec.width,spec.height)).rotated(deg_to_rad(float(spec.angle))))*scale)
	canvas.draw_polygon(corners,PackedColorArray([Color.WHITE]),PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]),tex)
