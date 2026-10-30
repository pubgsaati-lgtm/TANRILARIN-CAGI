extends RefCounted
## Runtime off-state rendering for the two legacy sprites with baked flames.
## The original art remains untouched; arbitrary toolkit assets retain their art.
static var cache: Dictionary = {}
static func texture(item: Dictionary, original: Texture2D) -> Texture2D:
	var path: String = str(item.get("asset",""))
	var lamps = preload("res://scripts/life/InteriorLamps.gd")
	if item.get("lamp_on",true) or path not in [lamps.LANTERN,lamps.SCONCE]: return original
	if cache.has(path): return cache[path]
	var image: Image = original.get_image()
	if image.is_compressed(): image.decompress()
	var height: int = mini(384,image.get_height())
	image.resize(maxi(1,roundi(float(image.get_width())*height/image.get_height())),height,Image.INTERPOLATE_LANCZOS)
	for y in image.get_height():
		for x in image.get_width():
			var color: Color = image.get_pixel(x,y)
			if color.a<=0: continue
			var uv := Vector2(float(x)/image.get_width(),float(y)/image.get_height())
			if path==lamps.SCONCE and uv.x>0.56 and uv.x<0.72 and uv.y<0.225:
				color.a = 0
			elif path==lamps.LANTERN:
				color.a *= smoothstep(0.2,0.85,color.a)
				if uv.x>0.435 and uv.x<0.565 and uv.y>0.035 and uv.y<0.15:
					var gray: float = color.get_luminance()*0.25
					color = Color(gray*0.85,gray*0.9,gray,color.a)
			image.set_pixel(x,y,color)
	var result := ImageTexture.create_from_image(image)
	cache[path] = result
	return result
