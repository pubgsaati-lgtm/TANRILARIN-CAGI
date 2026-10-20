extends RefCounted
const C = preload("res://scripts/life/LifeCatalog.gd")
const BRANCHES := {"hitabet":"Hitabet", "diplomacy":"Diplomasi", "management":"Yönetim", "wisdom":"Bilgelik", "organization":"Örgütlenme", "planning":"Planlama"}
static func defaults() -> Dictionary:
	return {"orders":{},"xp":0,"earned":0,"events":{},"abilities":{},"heir":"","used":{},"generation":0,"since":0.0,"represented_by_player":"","identity":"founder","name":"Kurucu","past":[],"council":"","last_day":0}
static func valid(v: Variant) -> bool:
	if not v is Dictionary: return false
	for f in ["xp","earned","generation","last_day"]:
		if not C.integer(v.get(f),0,1000000): return false
	if not (v.get("since") is float or v.get("since") is int) or not is_finite(float(v.since)) or v.since<0: return false
	for f in ["heir","identity","name","council","represented_by_player"]:
		if not v.get(f) is String or v[f].length()>160: return false
	for f in ["events","abilities","used"]:
		if not v.get(f) is Dictionary or v[f].size()>10000: return false
		for k in v[f]:
			if not k is String or k.length()>200 or v[f][k]!=true: return false
	for k in v.abilities:
		if not BRANCHES.has(k): return false
	if not v.get("past") is Array or v.past.size()>100: return false
	if int(v.generation)!=v.past.size() or int(v.generation)!=v.used.size() or int(v.xp)>int(v.earned): return false
	if v.generation==0 and (v.identity!="founder" or not v.represented_by_player.is_empty()): return false
	if v.generation>0 and (v.identity!=v.represented_by_player or not v.used.has(v.identity)): return false
	for p in v.past:
		if not p is Dictionary or not p.get("identity") is String or not p.get("name") is String or p.get("fate") not in ["dead","retired"]: return false
		if p.identity.length()>160 or p.name.length()>160: return false
	if not v.get("orders") is Dictionary or v.orders.size()>100: return false
	for key in v.orders:
		var order=v.orders[key]
		if not key is String or key.length()>80 or not order is Dictionary: return false
		if not order.get("actor") is String or not order.get("target") is String or order.actor.length()>160 or order.target.length()>160 or order.get("status") not in ["pending","failed","delivered"]: return false
		if not (order.get("due") is int or order.get("due") is float) or not is_finite(float(order.due)) or order.due<0: return false
	return true
