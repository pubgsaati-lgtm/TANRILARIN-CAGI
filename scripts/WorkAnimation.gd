extends RefCounted
## Full-body painted work cycles. Only exact identity/job pairs are supported.
const CharacterArt = preload("res://scripts/CharacterVisual.gd")
const CELL := 96
const FOOT := Vector2(48, 88)
const FPS := 5.0
const CYCLES := {"adult:Oduncu":"adult_axe", "farmer:Çiftçi":"farmer_hoe", "smith:Demirci":"smith_hammer"}
static var cache: Dictionary = {}
const ROWS := {"adult_axe":[0,320,620,920,1254], "farmer_hoe":[0,314,616,908,1254], "smith_hammer":[0,319,626,938,1254]}
const SCALES := {"adult_axe":0.24, "farmer_hoe":0.189, "smith_hammer":0.20}
const FOOT_X := {
	"adult_axe":[155,480,780,1100,170,475,800,1100,150,475,780,1100,160,480,790,1110],
	"farmer_hoe":[200,486,758,1076,195,486,807,1070,165,467,759,1080,165,479,758,1080],
	"smith_hammer":[184,482,775,1098,191,489,806,1117,169,472,762,1092,176,471,769,1095],
}
const FOOT_Y := {"adult_axe":[296,596,896,1194], "farmer_hoe":[297,600,898,1199], "smith_hammer":[315,626,936,1226]}

static func key(profile: Dictionary, skin: int = 0) -> String:
	if not preload("res://scripts/visual/SharedCharacterAnimation.gd").actor_for(profile).is_empty(): return ""
	return str(CYCLES.get(CharacterArt.kind(profile,skin)+":"+str(profile.get("job","")),""))

static func available(profile: Dictionary, skin: int = 0) -> bool:
	return not key(profile,skin).is_empty()

static func texture(profile: Dictionary, skin: int = 0) -> Texture2D:
	var name := key(profile,skin)
	if name.is_empty(): return null
	if cache.has(name): return cache[name]
	var source: Texture2D = load("res://assets/characters/work/"+name+".png")
	var image := source.get_image()
	var atlas := Image.create(CELL*4,CELL*4,false,Image.FORMAT_RGBA8)
	atlas.fill(Color.TRANSPARENT)
	var width: int = image.get_width()/4
	# A single scale for the whole sheet preserves body size through tool swings.
	var scale_factor: float = SCALES[name]
	for row in range(4):
		for col in range(4):
			var top: int = ROWS[name][row]
			var source_rect := Rect2i(col*width,top,width,int(ROWS[name][row+1])-top)
			var pose := image.get_region(source_rect)
			CharacterArt.clean_alpha(pose)
			var bounds := pose.get_used_rect()
			var crop := pose.get_region(bounds)
			crop.resize(maxi(1,roundi(bounds.size.x*scale_factor)),maxi(1,roundi(bounds.size.y*scale_factor)),Image.INTERPOLATE_LANCZOS)
			var used := crop.get_used_rect()
			var anchor := Vector2(float(FOOT_X[name][row*4+col])-col*width,float(FOOT_Y[name][row])-top)
			var destination := Vector2(col*CELL,row*CELL)+FOOT+(Vector2(bounds.position)-anchor)*scale_factor
			atlas.blit_rect(crop,used,Vector2i(destination.round())+used.position)
	var result := ImageTexture.create_from_image(atlas)
	cache[name] = result
	return result

static func frame_at(seconds: float, facing: int) -> int:
	return clampi(facing,0,3)*4+posmod(int(floor(seconds*FPS)),4)

static func apply(sprite: Sprite2D, profile: Dictionary, skin: int, seconds: float, facing: int) -> bool:
	if not available(profile,skin): return false
	sprite.texture = texture(profile,skin)
	sprite.hframes = 4
	sprite.vframes = 4
	sprite.offset = Vector2(0, CELL/2.0-FOOT.y)
	sprite.frame = frame_at(seconds,facing)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return true
