extends RefCounted
## Lamp switches are saved by stable object ID, separately from authored layouts.
const LANTERN := "res://assets/packs/dergah-kit/lantern.png"
const SCONCE := "res://assets/objects/ChatGPT Görseli 21 Eki 2026 07_48_44-4.png"

static func prepare(room) -> void:
	var switches: Dictionary = {}
	if room.life!=null:
		switches = room.life.state.data.properties.get(room.life.home_id,{}).get("lamp_states",{})
	for item in room.furniture:
		var asset: String = str(item.get("asset",""))
		if not item.has("effect") and asset in [LANTERN,SCONCE]:
			item.effect = {"kind":"candle","enabled":true,"x":float(item.width)*0.145 if asset==SCONCE else 0.0,"y":-float(item.height)*(0.32 if asset==SCONCE else 0.38),"scale":1.0}
		if can_toggle(item) and (switches.has(str(room.current_floor)+":"+identifier(item)) or switches.has(identifier(item))): item.lamp_on = bool(switches.get(str(room.current_floor)+":"+identifier(item),switches.get(identifier(item),true)))

	if room.life!=null:
		var group_states: Dictionary=room.life.state.data.properties.get(room.life.home_id,{}).get("area_switch_states",{})
		for source in room.furniture:
			var key:=str(room.current_floor)+":"+identifier(source)
			if source.get("behavior","")=="light_switch" and group_states.has(key):
				for lamp in preload("res://scripts/life/AreaLightSwitch.gd").targets(room.furniture,source):
					if not switches.has(str(room.current_floor)+":"+identifier(lamp)) and not switches.has(identifier(lamp)): lamp.lamp_on=bool(group_states[key])

static func identifier(item: Dictionary) -> String:
	return str(item.get("studio_id",item.get("id",item.get("seat_id",""))))

static func can_toggle(item: Dictionary) -> bool:
	var effect: Dictionary = item.get("effect",{})
	return effect.get("kind","") in ["candle","light"] and effect.get("enabled",false)

static func set_enabled(room, item: Dictionary, enabled: bool) -> void:
	if not can_toggle(item): return
	item.lamp_on = enabled
	if room.life!=null:
		var property: Dictionary = room.life.state.data.properties.get(room.life.home_id,{})
		if not property.is_empty():
			if not property.has("lamp_states"): property.lamp_states = {}
			property.lamp_states[str(room.current_floor)+":"+identifier(item)] = enabled
	room.queue_redraw()
	var lighting = room.get("material_lighting")
	if lighting!=null: lighting._process(0.0)
