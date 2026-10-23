extends RefCounted
const STATUS_IDS := ["illness","wound","nightmare","grief","disability","struck"]
static func number(value: Variant, minimum: float, maximum: float) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value>=minimum and value<=maximum
static func integer(value: Variant, minimum: int, maximum: int) -> bool:
	return number(value,minimum,maximum) and float(value)==floorf(float(value))
static func unique_ids(value: Variant, allowed: Array) -> bool:
	if not value is Array or value.size()>allowed.size(): return false
	var seen: Array = []
	for identifier in value:
		if identifier not in allowed or identifier in seen: return false
		seen.append(identifier)
	return true
static func statuses(value: Variant) -> bool:
	if not value is Dictionary or value.size()>STATUS_IDS.size(): return false
	for identifier in value:
		if identifier not in STATUS_IDS: return false
		var status = value[identifier]
		if not status is Dictionary or status.size()!=3: return false
		if not integer(status.get("severity"),1,100) or not number(status.get("started_at"),0,9000000000000): return false
		if status.get("expires_at")!=-1 and not number(status.get("expires_at"),float(status.started_at),9000000000000): return false
	return true
static func valid(value: Variant) -> bool:
	if not value is Dictionary or value.size()<5 or value.size()>7: return false
	for key in value:
		if key not in ["clues","stages","resolved","excavations","player","cave","mystery"]: return false
	if value.has("mystery") and not load("res://scripts/life/MysterySchema.gd").valid(value.mystery): return false
	if value.has("cave"):
		var room = value.cave
		if not room is Dictionary or room.size()!=3 or not room.get("inside") is bool: return false
		if not number(room.get("x"),0,1280) or not number(room.get("y"),0,720): return false
		if not preload("res://scripts/life/CaveInterior.gd").walkable(Vector2(room.x,room.y)): return false
		if room.inside and (not value.get("clues") is Array or "cave_map" not in value.clues): return false
	if not unique_ids(value.get("clues"),["cave_map","treasure_map","angel_mark"]) or not unique_ids(value.get("resolved"),["cave","dig","fairy","angel"]): return false
	if not value.get("stages") is Dictionary or value.stages.size()>1: return false
	if value.stages.has("dig") and not integer(value.stages.dig,0,2): return false
	for key in value.stages:
		if key!="dig": return false
	if not integer(value.get("excavations"),0,1): return false
	if not value.get("player") is Dictionary or value.player.size()!=1 or not statuses(value.player.get("life_statuses")): return false
	if ("cave" in value.resolved)!=("treasure_map" in value.clues): return false
	if "treasure_map" in value.clues and "cave_map" not in value.clues: return false
	if "angel" in value.resolved and "angel_mark" not in value.clues: return false
	if ("dig" in value.resolved)!=(int(value.excavations)==1): return false
	if (int(value.stages.get("dig",0))==2)!=("dig" in value.resolved): return false
	if int(value.stages.get("dig",0))>0 and "treasure_map" not in value.clues: return false
	if value.get("mystery",{}).get("mode","")=="tomb":
		if not value.get("cave",{}).get("inside",false) or "cave" not in value.resolved: return false
	return true
