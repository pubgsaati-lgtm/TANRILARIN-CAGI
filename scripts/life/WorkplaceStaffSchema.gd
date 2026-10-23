extends RefCounted
static func integer(value: Variant, minimum: int = 0, maximum: int = 9000000000000) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value>=minimum and value<=maximum and float(value)==floorf(float(value))
static func valid(value: Variant) -> bool:
	if not value is Dictionary or value.get("version")!=1 or not value.get("shops") is Dictionary: return false
	var assigned: Dictionary = {}
	var owners: Dictionary = {}
	for record in value.shops.values():
		if record is Dictionary and integer(record.get("owner"),0,1000000): owners[str(record.get("region",""))+":"+str(int(record.owner))] = true
	for identifier in value.shops:
		var record = value.shops[identifier]
		if not identifier is String or not record is Dictionary: return false
		if record.get("region") not in ["karakuyu","sile"] or not record.get("type") is String: return false
		if not integer(record.get("owner"),-1,1000000) or not integer(record.get("capacity"),0,12): return false
		if not record.get("workers") is Dictionary or record.workers.size()>12: return false
		for key in record.workers:
			var worker = record.workers[key]
			if not key is String or not key.is_valid_int() or not worker is Dictionary or int(key)==int(record.owner): return false
			var uid: String = str(record.region)+":"+key
			if assigned.has(uid) or owners.has(uid) or not integer(int(key),0,1000000): return false
			assigned[uid] = true
			if not integer(worker.get("last_hour"),-1) or not integer(worker.get("paid"),0) or not integer(worker.get("worked_hours"),0) or not integer(worker.get("arrears"),0): return false
	return true
