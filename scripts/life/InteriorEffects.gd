extends RefCounted

static func valid(value: Variant) -> bool:
	if not value is Dictionary or value.get("kind") not in ["none","candle","fire","steam","light"] or not value.get("enabled") is bool: return false
	var intensity = value.get("intensity",1.0)
	if not (intensity is int or intensity is float) or not is_finite(float(intensity)) or intensity<0 or intensity>5: return false
	for field in ["x","y","scale"]:
		var amount = value.get(field)
		if not (amount is float or amount is int) or not is_finite(amount): return false
	return absf(float(value.x))<=200 and absf(float(value.y))<=200 and float(value.scale)>=0.1 and float(value.scale)<=4

static func active(item: Dictionary, fire_lit: bool) -> bool:
	var effect: Dictionary = item.get("effect",{})
	if not item.get("lamp_on",true) or effect.is_empty() or not effect.get("enabled",true) or effect.get("kind","none")=="none": return false
	if effect.kind=="fire" or item.get("behavior","")=="fireplace": return fire_lit
	return true

static func draw(canvas: CanvasItem, item: Dictionary, elapsed: float, fire_lit: bool) -> void:
	if not active(item,fire_lit): return
	var effect: Dictionary = item.effect
	if effect.kind=="light": return # Illumination comes from InteriorLighting, without a painted flame.
	var origin := Vector2(effect.x,effect.y)
	var scale: float = effect.scale
	var phase := elapsed+float(hash(str(item.get("id","")))%100)/17.0
	if effect.kind=="steam":
		for index in range(5):
			var progress := fposmod(phase*0.32+index*0.2,1.0)
			var point := origin+Vector2(sin(progress*7+index)*8,-progress*45)*scale
			canvas.draw_circle(point,(3+progress*6)*scale,Color(0.82,0.85,0.86,(1-progress)*0.22))
	else:
		var intensity := 1.0+sin(phase*13)*0.12+sin(phase*21)*0.06
		var size := 2.5 if effect.kind=="fire" else 1.0
		preload("res://scripts/visual/MainInteriorMaterials.gd").warmth(canvas,origin,30*scale*size*intensity,0.8)
		for index in range(3 if effect.kind=="fire" else 1):
			var at := origin+Vector2((index-1)*8 if effect.kind=="fire" else 0,0)*scale
			var tip := at+Vector2(sin(phase*7+index)*2,-12*intensity)*scale*size
			canvas.draw_colored_polygon(PackedVector2Array([at+Vector2(-4,1)*scale*size,tip,at+Vector2(4,1)*scale*size]),Color("ef8c2f"))
			canvas.draw_circle(at+Vector2(0,-3)*scale*size,2.5*scale*size,Color("ffe7a0"))
