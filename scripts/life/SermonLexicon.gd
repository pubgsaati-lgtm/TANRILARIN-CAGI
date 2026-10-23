extends RefCounted
## Strictly data-driven sermon response phrases. Never executes user text.
const PATH := "res://content/living/sermon_phrases.json"
const ANALYZER := preload("res://scripts/SermonAnalyzer.gd")
const AXES := ["interest","attention","anger","doubt","love"]

static func valid(document: Variant) -> bool:
	if not document is Dictionary or document.get("schema_version")!=1 or not document.get("rules") is Array:
		return false
	if document.rules.size()>80:
		return false
	var seen: Array[String] = []
	for rule in document.rules:
		if not rule is Dictionary or not rule.get("phrase") is String or not rule.get("axis") is String:
			return false
		var phrase: String = str(rule.phrase).strip_edges()
		if phrase.length()<2 or phrase.length()>80 or not rule.axis in AXES:
			return false
		if seen.has(ANALYZER.fold(phrase)):
			return false
		seen.append(ANALYZER.fold(phrase))
		var strength = rule.get("strength")
		if not (strength is int or strength is float) or not is_finite(float(strength)) or float(strength)!=floorf(float(strength)) or abs(float(strength))>4:
			return false
	return true

static func load_rules() -> Array:
	if not FileAccess.file_exists(PATH):
		return []
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not valid(parsed):
		push_warning("Sermon phrase JSON failed validation; original sermon rules retained.")
		return []
	return parsed.rules

static func normalize(text: String) -> String:
	var pattern := RegEx.new()
	pattern.compile("[^a-z0-9]+")
	return " "+pattern.sub(ANALYZER.fold(text)," ",true).strip_edges()+" "

static func evaluate(text: String, profile: Dictionary, preset: Array = []) -> Dictionary:
	var result := {"interest":0,"attention":0,"anger":0,"doubt":0,"love":0}
	var rules: Array = load_rules() if preset.is_empty() else preset
	var normalized: String = normalize(text)
	for rule in rules:
		if not rule is Dictionary or not rule.get("phrase") is String or rule.get("axis") not in AXES:
			continue
		var phrase: String = normalize(str(rule.phrase)).strip_edges()
		if not normalized.contains(" "+phrase+" "):
			continue
		var value: int = clampi(int(rule.get("strength",0)),-4,4)
		var axis: String = str(rule.axis)
		if axis == "attention" and str(profile.get("trait","")) in ["meraklı","şüpheci"]:
			value += 1 if value>0 else 0
		result[axis] = clampi(int(result[axis])+value,-8,8)
	return result
