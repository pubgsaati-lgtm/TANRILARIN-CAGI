extends RefCounted
static func valid(item: Dictionary) -> bool:
	if item.has("switchable") and not item.switchable is bool: return false
	if item.get("behavior","")!="light_switch": return true
	var r=item.get("switch_area",{})
	if not r is Dictionary: return false
	for key in ["x","y","width","height"]:
		var v=r.get(key)
		if not (v is int or v is float) or not is_finite(float(v)): return false
	return r.x>=0 and r.y>=0 and r.width>0 and r.height>0 and r.x+r.width<=1280 and r.y+r.height<=720
static func targets(items: Array, source: Dictionary) -> Array:
	var result: Array=[]
	if not valid(source): return result
	var r: Dictionary=source.switch_area
	var area:=Rect2(r.x,r.y,r.width,r.height)
	for item in items:
		if item.get("switchable",false) and item.get("effect",{}).get("kind","")=="light" and item.effect.get("enabled",false) and item.get("behavior","")!="fireplace" and area.has_point(Vector2(item.x,item.y)):
			result.append(item)
	return result
static func toggle(home, source: Dictionary) -> void:
	var linked:=targets(home.furniture,source)
	if linked.is_empty(): home._set_status("Bu alanda anahtara bağlı elektrikli ışık yok."); return
	var enabled:=false
	for item in linked:
		if not item.get("lamp_on",true): enabled=true
	for item in linked: preload("res://scripts/life/InteriorLamps.gd").set_enabled(home,item,enabled)
	var property: Dictionary=home.life.state.data.properties.get(home.life.home_id,{})
	if not property.has("area_switch_states"): property.area_switch_states={}
	property.area_switch_states[str(home.current_floor)+":"+preload("res://scripts/life/InteriorLamps.gd").identifier(source)]=enabled
	home._set_status("%d ışık %s." % [linked.size(),"açıldı" if enabled else "kapatıldı"])
