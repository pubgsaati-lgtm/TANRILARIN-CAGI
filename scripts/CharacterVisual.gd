extends RefCounted
## Generated source atlases stay intact; normalize each cell once at load time.
## Foot origin is (32, 60), with 4px transparent margin below every pose.
const CELL := 64
static var cache: Dictionary = {}

static func kind(profile: Dictionary = {}, skin: int = 0) -> String:
	if int(profile.get("age",30)) < 16 or profile.get("is_child",false): return "child"
	var gender := str(profile.get("gender",""))
	if gender in ["female","woman","Kadın","kadın"]: return "woman"
	if gender.is_empty() and skin%3==1: return "woman"
	return "adult"

static func texture(profile: Dictionary = {}, skin: int = 0) -> Texture2D:
	var key := kind(profile,skin)
	if cache.has(key): return cache[key]
	var original: Texture2D = load("res://assets/characters/generated/"+key+".png")
	var image := original.get_image()
	var width: int = image.get_width()/4
	var height: int = image.get_height()/4
	var atlas := Image.create(CELL*4,CELL*4,false,Image.FORMAT_RGBA8)
	atlas.fill(Color.TRANSPARENT)
	for row in range(4):
		for col in range(4):
			# Both side views share the same verified right-facing anatomy.
			var source_row := 2 if row==1 else row
			var cell := image.get_region(Rect2i(col*width,source_row*height,width,height))
			clean_alpha(cell)
			var bounds := cell.get_used_rect()
			var cropped := cell.get_region(bounds)
			if row==1: cropped.flip_x()
			var target_height := 42 if key=="child" else 52
			var target_width := maxi(1,roundi(float(cropped.get_width())*target_height/cropped.get_height()))
			cropped.resize(target_width,target_height,Image.INTERPOLATE_LANCZOS)
			var final_bounds := cropped.get_used_rect()
			atlas.blit_rect(cropped,final_bounds,Vector2i(col*CELL+(CELL-final_bounds.size.x)/2,row*CELL+60-final_bounds.size.y))
	var result := ImageTexture.create_from_image(atlas)
	cache[key] = result
	return result

static func setup(sprite: Sprite2D, profile: Dictionary = {}, skin: int = 0) -> void:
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
		canvas.draw_texture_rect_region(tex,Rect2(at-Vector2(32,60),Vector2(64,64)),src)
		return
	var sitting := seated_texture(profile,skin)
	canvas.draw_texture_rect_region(sitting,Rect2(at-Vector2(32,60),Vector2(64,64)),Rect2(Vector2(clampi(facing,0,3)*64,0),Vector2(64,64)))

static func clean_alpha(image: Image) -> void:
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var pixel := image.get_pixel(x,y)
			if pixel.a<0.25: image.set_pixel(x,y,Color.TRANSPARENT)

static func seated_texture(profile: Dictionary = {}, skin: int = 0) -> Texture2D:
	var identity := kind(profile,skin)
	var key := identity+"_seated"
	if cache.has(key): return cache[key]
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
