extends RefCounted

const DEFAULTS := {
	"schema_version":1,
	"storage":{"gift_trust":75,"gift_keep":1},
	"burials":{"delay":180,"ceremony_window":60},
	"escort":{"maximum":10,"loyalty":30,"hunger_limit":80,"radius":65},
	"family":{"birth_days":270,"old_age":85},
	"ranks":{"student":5,"teacher":15,"senior":30,"leader":50},
	"official":{"knowledge":20,"lessons":3,"respect":20,"misses":5}
}
const LIMITS := {
	"storage":{"gift_trust":[0,100],"gift_keep":[1,20]},
	"burials":{"delay":[60,1440],"ceremony_window":[15,60]},
	"escort":{"maximum":[1,10],"loyalty":[0,100],"hunger_limit":[20,90],"radius":[40,100]},
	"family":{"birth_days":[90,360],"old_age":[65,100]},
	"ranks":{"student":[1,100],"teacher":[1,100],"senior":[1,100],"leader":[1,100]},
	"official":{"knowledge":[1,100],"lessons":[1,100],"respect":[0,100],"misses":[1,5]}
}
var config: Dictionary = DEFAULTS.duplicate(true)
var error := ""

func load_config(path: String) -> bool:
	var parser := JSON.new()
	if not FileAccess.file_exists(path) or parser.parse(FileAccess.get_file_as_string(path))!=OK or not parser.data is Dictionary:
		error = "Yaşayan dünya ayarları okunamadı; son geçerli ayarlar korunuyor."
		return false
	return apply(parser.data)

func apply(candidate: Dictionary) -> bool:
	error = "Yaşayan dünya ayarları geçersiz; son geçerli ayarlar korunuyor."
	if candidate.get("schema_version")!=1 or candidate.size()!=DEFAULTS.size(): return false
	for section in LIMITS:
		if not candidate.get(section) is Dictionary or candidate[section].size()!=LIMITS[section].size(): return false
		for field in LIMITS[section]:
			var bounds: Array = LIMITS[section][field]
			if not preload("res://scripts/life/LivingSchema.gd").integer(candidate[section].get(field),bounds[0],bounds[1]): return false
	var previous := 0
	for rank in ["student","teacher","senior","leader"]:
		if int(candidate.ranks[rank])<=previous: return false
		previous = int(candidate.ranks[rank])
	config = candidate.duplicate(true)
	error = ""
	return true
