extends RefCounted
const DREAMS := ["rings","flood","ash","mirror","procession","stars"]
const REGIONS := ["sanctum","barrow","spring","observatory"]
const ENCOUNTERS := ["whisper","scribe","mourner","keeper","reed","double","bell","watcher"]
const RITUALS := ["ring_vigil","ash_sun","water_memory","leaf_farewell","rain_wave","quiet_seed","star_watch","dawn_lens"]
const SYMBOLS := ["ring","sun","wave","leaf","star"]
const LINKS := {"sanctum":["cave","cave_map"],"barrow":["dig","treasure_map"],"spring":["fairy",""],"observatory":["angel","angel_mark"]}
const FIELDS := {
	"dreams":["id","name","text","listen","follow","question","calm","shadow","reason","branch","reward"],
	"regions":["id","name","site","clue","color","rooms"],
	"rooms":["name","text","symbol","obstacles"],
	"encounters":["id","region","room","name","text","item","kind","gentle","investigate","force"],
	"rituals":["id","region","name","symbol","item","amount","start","end","minutes","weather","max_fear","branch","knowledge","success"]
}
static func integer(v: Variant, low: int, high: int) -> bool:
	return (v is int or v is float) and is_finite(v) and v>=low and v<=high and float(v)==floorf(v)
static func words(row: Dictionary, fields: Array, maximum: int = 2000) -> bool:
	for field in fields:
		if not row.get(field) is String or row[field].strip_edges().is_empty() or row[field].length()>maximum: return false
	return true
static func shape(row: Dictionary, fields: Array) -> bool:
	return row.size()==fields.size() and fields.all(func(key): return row.has(key))
static func rows(value: Variant, ids: Array) -> bool:
	if not value is Array or value.size()!=ids.size(): return false
	var seen: Array = []
	for row in value:
		if not row is Dictionary or row.get("id") not in ids or row.id in seen: return false
		seen.append(row.id)
	return true
static func valid(value: Variant) -> bool:
	if not value is Dictionary or value.size()!=4: return false
	if not rows(value.get("dreams"),DREAMS) or not rows(value.get("regions"),REGIONS) or not rows(value.get("encounters"),ENCOUNTERS) or not rows(value.get("rituals"),RITUALS): return false
	for section in ["dreams","regions","encounters","rituals"]:
		for row in value[section]:
			if not shape(row,FIELDS[section]) or not words(row,["name"],100): return false
	for row in value.dreams:
		if not words(row,["name","text","listen","follow","question","calm","shadow","reason"]) or row.get("branch") not in ["ilahi","kara"] or not integer(row.get("reward"),1,10): return false
		if not words(row,["listen","follow","question"],100): return false
	for row in value.regions:
		if not words(row,["name","color"]) or row.color.length()!=6 or not row.color.is_valid_hex_number(false) or row.site!=LINKS[row.id][0] or row.clue!=LINKS[row.id][1]: return false
		if not row.get("rooms") is Array or row.rooms.size()!=3: return false
		for room in row.rooms:
			if not room is Dictionary or not shape(room,FIELDS.rooms) or not words(room,["name","text"]) or not words(room,["name"],100) or room.get("symbol") not in SYMBOLS or not room.get("obstacles") is Array or room.obstacles.size()>8: return false
			for box in room.obstacles:
				if not box is Array or box.size()!=4: return false
				for n in box:
					if not integer(n,0,800): return false
				if box[2]<10 or box[3]<10 or box[0]+box[2]>755 or box[1]+box[3]>460: return false
				var rect := Rect2(box[0],box[1],box[2],box[3]).grow(16)
				# Keep a connected central aisle and all four interactive locations reachable.
				if rect.intersects(Rect2(360,65,80,395)) or rect.intersects(Rect2(45,65,710,80)) or rect.intersects(Rect2(45,410,710,50)): return false
	for row in value.encounters:
		if not words(row,["name","text","gentle","investigate","force"]) or row.get("region") not in REGIONS or not integer(row.get("room"),0,1) or row.get("item") not in ["food.bread","food.water","core.herb","core.wax"] or row.get("kind") not in ["trick","presence","ambiguous"]: return false
		var index: int = ENCOUNTERS.find(row.id)
		if row.region!=REGIONS[int(index/2)] or int(row.room)!=index%2: return false
	for region in REGIONS:
		for room in [0,1]:
			var count := 0
			for row in value.encounters:
				if row.region==region and row.room==room: count += 1
			if count!=1: return false
		var count := 0
		for row in value.rituals:
			if row.get("region")==region: count += 1
		if count!=2: return false
	for row in value.rituals:
		if not words(row,["name","success"]) or row.get("region") not in REGIONS or row.get("symbol") not in SYMBOLS or row.get("item") not in ["core.wax","core.chalk","core.herb","food.water"] or row.get("branch") not in ["ilahi","kara"] or row.get("weather") not in ["any","rain","clear"]: return false
		if not integer(row.get("amount"),1,10) or not integer(row.get("start"),0,23) or not integer(row.get("end"),0,23) or not integer(row.get("minutes"),5,120) or not integer(row.get("max_fear"),0,100) or not integer(row.get("knowledge"),1,10): return false
		if row.region!=REGIONS[int(RITUALS.find(row.id)/2)]: return false
	return true
