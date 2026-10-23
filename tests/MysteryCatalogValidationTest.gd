extends SceneTree
const CATALOG = preload("res://scripts/life/MysteryCatalog.gd")
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(value: bool, caption: String) -> void:
	if not value: failures.append(caption)
func run() -> void:
	var source = JSON.parse_string(FileAccess.get_file_as_string("res://content/living/mystery_chapter.json"))
	check(CATALOG.valid(source),"shipped catalog validates including JSON numeric types")
	for section in ["dreams","regions","encounters","rituals"]:
		var missing: Dictionary = source.duplicate(true)
		missing[section].pop_back()
		check(not CATALOG.valid(missing),"missing "+section)
		var duplicate: Dictionary = source.duplicate(true)
		duplicate[section][1].id = duplicate[section][0].id
		check(not CATALOG.valid(duplicate),"duplicate "+section)
		var extra: Dictionary = source.duplicate(true)
		extra[section][0].unsupported = true
		check(not CATALOG.valid(extra),"unsupported field "+section)
	var swap: Dictionary = source.duplicate(true)
	swap.encounters[0].region = "barrow"
	swap.encounters[2].region = "sanctum"
	check(not CATALOG.valid(swap),"balanced remapping cannot change saved encounter identity")
	swap = source.duplicate(true)
	swap.rituals[0].region = "barrow"
	swap.rituals[2].region = "sanctum"
	check(not CATALOG.valid(swap),"balanced remapping cannot change saved ritual identity")
	for box in [[400,80,20,20],[700,150,10,10],[340,250,15,20],[100,395,20,20],[100,100,-20,20],[100,100,1.5,20],[100,100,NAN,20]]:
		var candidate: Dictionary = source.duplicate(true)
		candidate.regions[0].rooms[0].obstacles = [box]
		check(not CATALOG.valid(candidate),"unwalkable or malformed obstacle "+str(box))
	for entry in [["amount",1,10],["start",0,23],["end",0,23],["minutes",5,120],["max_fear",0,100],["knowledge",1,10]]:
		for bad in [entry[1]-1,entry[2]+1,1.25,"5",NAN,INF,null]:
			var candidate: Dictionary = source.duplicate(true)
			candidate.rituals[0][entry[0]] = bad
			check(not CATALOG.valid(candidate),"invalid ritual "+entry[0]+" "+str(bad))
		for good in [entry[1],entry[2]]:
			var candidate: Dictionary = source.duplicate(true)
			candidate.rituals[0][entry[0]] = good
			check(CATALOG.valid(candidate),"inclusive ritual bound "+entry[0])
	for message in failures: push_error(message)
	if failures.is_empty(): print("MysteryCatalogValidationTest PASS")
	quit(0 if failures.is_empty() else 1)
