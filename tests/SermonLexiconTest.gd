extends SceneTree
const RULES := preload("res://scripts/life/SermonLexicon.gd")
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var document: Dictionary = {"schema_version":1,"rules":[{"phrase":"birlikte çalışalım","axis":"love","strength":2}]}
	if not RULES.valid(document):
		push_error("SermonLexicon valid rules refused")
		quit(1)
		return
	if not RULES.valid(JSON.parse_string(JSON.stringify(document))) or RULES.load_rules().is_empty():
		push_error("SermonLexicon JSON integer-valued numbers rejected")
		quit(1)
		return
	var fractional := document.duplicate(true)
	fractional.rules[0].strength = 1.5
	if RULES.valid(fractional):
		push_error("Fractional phrase strength accepted")
		quit(1)
		return
	var hit: Dictionary = RULES.evaluate("Köylüler, birlikte çalışalım.",{"trait":"meraklı"},document.rules)
	if int(hit.love)!=2 or int(hit.anger)!=0:
		push_error("SermonLexicon match failed")
		quit(1)
		return
	hit = RULES.evaluate("Yalnızca bekleyelim.",{"trait":"meraklı"},document.rules)
	if int(hit.love)!=0:
		push_error("SermonLexicon false positive")
		quit(1)
		return
	document.rules[0].strength=999
	if RULES.valid(document):
		push_error("SermonLexicon unbounded rule accepted")
		quit(1)
		return
	print("SermonLexiconTest PASS")
	quit(0)
