extends RefCounted
const DEFAULTS := {"schema_version":1,"carry":24,"dig":12,"lower":5,"cover":8,"prayer":10,"invitation_timeout":120,"mourning_days":3}
static func valid(value: Variant) -> bool:
	if not value is Dictionary or value.get("schema_version")!=1: return false
	for key in ["carry","dig","lower","cover","prayer","invitation_timeout","mourning_days"]:
		if not value.get(key) is float and not value.get(key) is int: return false
		if not is_finite(float(value[key])) or float(value[key])!=floorf(float(value[key])): return false
		if float(value[key])<1 or float(value[key])>1440: return false
	return value.prayer==10 and value.mourning_days<=30
static func load_rules() -> Dictionary:
	var value: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://content/living/funerals.json"))
	return value if valid(value) else DEFAULTS.duplicate(true)
static func valid_record(record: Dictionary) -> bool:
	if not record.has("funeral_stage"): return true
	if record.funeral_stage not in ["queued","carry","dig","lower","cover","prayer","amin","done"]: return false
	if record.get("invitation","") not in ["none","pending","accepted","substitute"]: return false
	if record.get("buried",false)!=(record.funeral_stage=="done"): return false
	for key in ["stage_at","invite_until","source_x","source_y","completed_at"]:
		if not record.has(key): continue
		if not record[key] is float and not record[key] is int: return false
		if not is_finite(float(record[key])) or float(record[key])<0: return false
	return record.has("stage_at") and record.has("invite_until")
