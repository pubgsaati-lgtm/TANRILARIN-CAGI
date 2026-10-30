extends RefCounted
## Generated source atlases stay intact; normalize each cell once at load time.
## Foot origin is (32, 60), with 4px transparent margin below every pose.
const CELL := 64
const PLAYER_PROFILE := {"appearance":"young_bearded_player","age":18,"gender":"male","uid":"player"}
static var cache: Dictionary = {}
# Cosmetic, deterministic tints give repeated base atlases distinct outfits.
# The original PNG atlases remain untouched and UID fixes appearance on reload.
const OUTFIT_TINTS := [Color.WHITE,Color("#cfd6e5"),Color("#e3d4bd"),Color("#c3dbc6"),Color("#e1c5c5"),Color("#d4cfe2"),Color("#d6caba"),Color("#c4d8dc")]

static func outfit_tint(profile: Dictionary = {}, skin: int = 0) -> Color:
	if profile.get("appearance","")=="young_bearded_player": return Color.WHITE
	var identity: String = str(profile.get("appearance_seed",profile.get("uid",profile.get("id",skin))))
	return OUTFIT_TINTS[posmod(identity.hash(),OUTFIT_TINTS.size())]


const EXTENDED := ["elder", "farmer", "smith"]
# Inspected transparent row gutters; generation does not guarantee equal row spacing.
const SOURCE_ROWS := {
	"elder": [0,286,547,808,1055,1254],
	"farmer": [0,273,529,786,1042,1254],
	"smith": [0,285,547,806,1058,1254],
}

static func kind(profile: Dictionary = {}, skin: int = 0) -> String:
	if profile.get("appearance","")=="young_bearded_player": return "young_bearded_player"
	if int(profile.get("age",30)) < 16 or profile.get("is_child",false): return "child"
	var gender := str(profile.get("gender",""))
	var female := gender in ["female","woman","Kadın","kadın"] or (gender.is_empty() and posmod(skin,3)==1)
	var job := str(profile.get("job",""))
	# UID is immutable across population ordering, movement and save reloads.
	var identifier := str(profile.get("appearance_seed",profile.get("uid",profile.get("id",""))))
	var variant := posmod(identifier.hash(),2) if not identifier.is_empty() else 0
	if female:
		return "farmer" if job in ["Çiftçi","Şifacı","Terzi"] or variant==1 else "woman"
	if int(profile.get("age",30))>=60: return "elder"
	if job in ["Demirci","Madenci","Marangoz"]: return "smith"
	# Alternate strong builds are also suitable for other manual occupations.
	if variant==1 and job in ["Oduncu","İşçi","İnşaatçı"]: return "smith"
	return "adult"

static func texture(profile: Dictionary = {}, skin: int = 0) -> Texture2D:
	var key := kind(profile,skin)
	if key=="young_bearded_player": return player_atlas(false)
	if key=="elder": return elder_atlas(false)
	var shared_model: String = preload("res://scripts/visual/SharedCharacterAnimation.gd").actor_for(profile)
	if not shared_model.is_empty(): return shared_atlas(shared_model,false)
	if cache.has(key): return cache[key]
	var original: Texture2D = load("res://assets/characters/generated/"+key+".png")
	var image := original.get_image()
	var width: int = image.get_width()/4
	var height: int = image.get_height()/(5 if key in EXTENDED else 4)
	var atlas := Image.create(CELL*4,CELL*4,false,Image.FORMAT_RGBA8)
	atlas.fill(Color.TRANSPARENT)
	for row in range(4):
		for col in range(4):
			# Both side views share the same verified right-facing anatomy.
			var source_row := 2 if row==1 else row
			var top: int = SOURCE_ROWS[key][source_row] if key in EXTENDED else source_row*height
			var bottom: int = SOURCE_ROWS[key][source_row+1] if key in EXTENDED else top+height
			var cell := image.get_region(Rect2i(col*width,top,width,bottom-top))
			clean_alpha(cell)
			var bounds := cell.get_used_rect()
			var cropped := cell.get_region(bounds)
			if row==1: cropped.flip_x()
			var target_height := 42 if key=="child" else 52
			var target_width := clampi(roundi(float(cropped.get_width())*target_height/cropped.get_height()),1,60)
			cropped.resize(target_width,target_height,Image.INTERPOLATE_LANCZOS)
			var final_bounds := cropped.get_used_rect()
			atlas.blit_rect(cropped,final_bounds,Vector2i(col*CELL+(CELL-final_bounds.size.x)/2,row*CELL+60-final_bounds.size.y))
	var result := ImageTexture.create_from_image(atlas)
	cache[key] = result
	return result

static func setup(sprite: Sprite2D, profile: Dictionary = {}, skin: int = 0) -> void:
	sprite.scale = Vector2.ONE
	sprite.texture = texture(profile,skin)
	sprite.hframes = 4
	sprite.vframes = 4
	sprite.offset = Vector2(0,-28)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

static func direction(delta: Vector2, previous: int = 0) -> int:
	if delta.length_squared()<0.01: return previous
	if absf(delta.x)>absf(delta.y): return 2 if delta.x>0 else 1
	return 0 if delta.y>0 else 3

static func paint(canvas: CanvasItem, at: Vector2, profile: Dictionary, skin: int, facing: int, frame: int, seated: float = 0.0) -> void:
	var tex := texture(profile,skin)
	var src := Rect2(Vector2(frame%4,clampi(facing,0,3))*CELL,Vector2(CELL,CELL))
	if seated<=0.01:
		canvas.draw_texture_rect_region(tex,Rect2(at-Vector2(32,60),Vector2(64,64)),src,outfit_tint(profile,skin))
		return
	var sitting := seated_texture(profile,skin)
	canvas.draw_texture_rect_region(sitting,Rect2(at-Vector2(32,60),Vector2(64,64)),Rect2(Vector2(clampi(facing,0,3)*64,0),Vector2(64,64)),outfit_tint(profile,skin))

static func clean_alpha(image: Image) -> void:
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var pixel := image.get_pixel(x,y)
			if pixel.a<0.25: image.set_pixel(x,y,Color.TRANSPARENT)

static func seated_texture(profile: Dictionary = {}, skin: int = 0) -> Texture2D:
	var identity := kind(profile,skin)
	if identity=="young_bearded_player": return player_atlas(true)
	if identity=="elder": return elder_atlas(true)
	var shared_model: String = preload("res://scripts/visual/SharedCharacterAnimation.gd").actor_for(profile)
	if not shared_model.is_empty(): return shared_atlas(shared_model,true)
	var key := identity+"_seated"
	if cache.has(key): return cache[key]
	if identity in EXTENDED: return extended_seated(identity,key)
	var original: Texture2D = load("res://assets/characters/generated/seated.png")
	var image := original.get_image()
	var row: int = {"adult":0,"woman":1,"child":2}[identity]
	# Source was visually inspected: columns are right, left in the generated sheet.
	var starts := [180,450,720,1000,1280]
	var rows := [0,385,760,1086]
	var atlas := Image.create(256,64,false,Image.FORMAT_RGBA8)
	atlas.fill(Color.TRANSPARENT)
	for facing in range(4):
		var col: int = [0,2,1,3][facing]
		var cell := image.get_region(Rect2i(starts[col],rows[row],starts[col+1]-starts[col],rows[row+1]-rows[row]))
		clean_alpha(cell)
		var cropped := cell.get_region(cell.get_used_rect())
		var height := 34 if identity=="child" else 42
		var width := roundi(float(cropped.get_width())*height/cropped.get_height())
		cropped.resize(width,height,Image.INTERPOLATE_LANCZOS)
		var bounds := cropped.get_used_rect()
		atlas.blit_rect(cropped,bounds,Vector2i(facing*64+(64-bounds.size.x)/2,60-bounds.size.y))
	var result := ImageTexture.create_from_image(atlas)
	cache[key] = result
	return result


static func extended_seated(identity: String, key: String) -> Texture2D:
	# Dedicated chair poses keep knees at 90 degrees and shins vertical.
	var original: Texture2D = load("res://assets/characters/generated/seated_diverse.png")
	var image := original.get_image()
	var width: int = image.get_width()/4
	var row: int = {"elder":0,"farmer":1,"smith":2}[identity]
	var rows := [0,410,818,1254]
	var atlas := Image.create(256,64,false,Image.FORMAT_RGBA8)
	atlas.fill(Color.TRANSPARENT)
	for facing in range(4):
		var cell := image.get_region(Rect2i(facing*width,rows[row],width,rows[row+1]-rows[row]))
		clean_alpha(cell)
		var cropped := cell.get_region(cell.get_used_rect())
		var target_width := clampi(roundi(float(cropped.get_width())*42/cropped.get_height()),1,60)
		cropped.resize(target_width,42,Image.INTERPOLATE_LANCZOS)
		var bounds := cropped.get_used_rect()
		atlas.blit_rect(cropped,bounds,Vector2i(facing*64+(64-bounds.size.x)/2,60-bounds.size.y))
	var result := ImageTexture.create_from_image(atlas)
	cache[key] = result
	return result

static func player_atlas(seated: bool) -> Texture2D:
	var key := "young_bearded_seated" if seated else "young_bearded_walk"
	if cache.has(key): return cache[key]
	var animation = preload("res://scripts/visual/FounderAnimation.gd")
	var clip: String = "chair_idle" if seated else "walk"
	var source: Texture2D = animation.texture(clip)
	var image := source.get_image()
	var frames: int = int(animation.clip_info(clip).frames)
	var atlas := Image.create(256,64 if seated else 256,false,Image.FORMAT_RGBA8)
	atlas.fill(Color.TRANSPARENT)
	for row in range(1 if seated else 4):
		for col in range(4):
			var source_row: int = col if seated else row
			var source_col: int = 0 if seated else int(col*frames/4)
			var cell := image.get_region(Rect2i(source_col*128,source_row*128,128,128))
			clean_alpha(cell)
			var cropped := cell.get_region(cell.get_used_rect())
			var height := 42 if seated else 52
			var width := clampi(roundi(float(cropped.get_width())*height/cropped.get_height()),1,60)
			cropped.resize(width,height,Image.INTERPOLATE_LANCZOS)
			atlas.blit_rect(cropped,cropped.get_used_rect(),Vector2i(col*64+(64-width)/2,row*64+60-height))
	var result := ImageTexture.create_from_image(atlas)
	cache[key] = result
	return result

static func elder_atlas(seated: bool) -> Texture2D:
	return shared_atlas("elder",seated)

static func shared_atlas(model: String, seated: bool) -> Texture2D:
	var key := "shared_"+model+("_seated" if seated else "_walk")
	if cache.has(key): return cache[key]
	var library = preload("res://scripts/visual/SharedCharacterAnimation.gd")
	var clip := "chair_idle" if seated else ("elder_walk" if model=="elder" else "walk")
	var original: Texture2D = library.texture(model,clip)
	if original==null: return null
	var source := original.get_image()
	var frames: int = int(library.info(model,clip).frames)
	var atlas := Image.create(256,64 if seated else 256,false,Image.FORMAT_RGBA8)
	atlas.fill(Color.TRANSPARENT)
	for row in range(1 if seated else 4):
		for col in range(4):
			var cell := source.get_region(Rect2i((0 if seated else int(col*frames/4))*128,(col if seated else row)*128,128,128))
			var cropped := cell.get_region(cell.get_used_rect())
			var height := 42 if seated else 52
			var width := clampi(roundi(float(cropped.get_width())*height/cropped.get_height()),1,60)
			cropped.resize(width,height,Image.INTERPOLATE_LANCZOS)
			atlas.blit_rect(cropped,cropped.get_used_rect(),Vector2i(col*64+(64-width)/2,row*64+60-height))
	var result := ImageTexture.create_from_image(atlas)
	cache[key]=result
	return result
