extends "res://scripts/life/LifeService.gd"

const EVENTS := ["aid","heal","nightmare","fire","assault","prayer","grave_prayer","property_transfer","gather","lesson","death","hauling"]
const EFFECTS := ["trust","fear","hostility","ilahi","cinni"]
var config: Dictionary = {"schema_version":1,"rules":{}}
var error := ""

func setup(system) -> void:
	super.setup(system)
	load_config("res://content/living/events.json")

func load_config(path: String) -> bool:
	var parser := JSON.new()
	if not FileAccess.file_exists(path) or parser.parse(FileAccess.get_file_as_string(path))!=OK:
		error = "Olay JSON'u okunamadı; önceki kurallar korunuyor."
		return false
	return install(parser.data)

func install(candidate: Variant) -> bool:
	error = "Olay kuralları geçersiz; son geçerli kurallar korunuyor."
	if not candidate is Dictionary or candidate.get("schema_version")!=1 or not candidate.get("rules") is Dictionary or candidate.rules.size()>1000: return false
	for identifier in candidate.rules:
		var rule = candidate.rules[identifier]
		if not identifier is String or identifier.is_empty() or identifier.length()>80 or not rule is Dictionary: return false
		if rule.get("event") not in EVENTS or not rule.get("follower_only") is bool or not rule.get("message") is String or rule.message.length()>300: return false
		for field in ["minimum_trust","minimum_age","cooldown"]:
			if not preload("res://scripts/life/LivingSchema.gd").integer(rule.get(field),0,10080 if field=="cooldown" else 100): return false
		if not rule.get("effects") is Dictionary: return false
		for effect in rule.effects:
			if effect not in EFFECTS or not preload("res://scripts/life/LivingSchema.gd").integer(rule.effects[effect],-100,100): return false
	config = candidate.duplicate(true)
	error = ""
	return true

func dispatch(event: String, target: String, receipt: String) -> void:
	if event not in EVENTS or receipt.is_empty(): return
	life.stories.record(event,target)
	if state.data.properties.has(target):
		var property: Dictionary = state.data.properties[target]
		var affected: Array = life.property_links.owners(property)
		for identifier in property.residents:
			var resident: Dictionary = life.regions.profile(property.region,int(identifier))
			if not resident.is_empty() and resident not in affected: affected.append(resident)
		for resident in affected: dispatch(event,str(resident.get("uid","")),receipt)
		return
	var person: Dictionary = life.operations.profile(target)
	if event=="aid" and not person.is_empty():
		life.consequences.observe("aid",target,receipt+":"+target)
		life.leadership.event(receipt+":"+target,"help")
	var ledger: Dictionary = life.powers.data()
	for identifier in config.rules:
		var rule: Dictionary = config.rules[identifier]
		if rule.event!=event: continue
		if int(person.get("trust",0))<rule.minimum_trust or int(person.get("age",0))<rule.minimum_age: continue
		if rule.follower_only and not person.get("follower",false): continue
		var key: String = "event:"+identifier+":"+target
		var token: String = key+":"+receipt
		if state.data.receipts.has(token) or float(ledger.cooldowns.get(key,-1))>state.now(): continue
		state.data.receipts[token] = true
		ledger.cooldowns[key] = state.now()+int(rule.cooldown)
		for effect in rule.effects:
			if effect in ["ilahi","cinni"]: ledger.powers[effect] = clampi(int(ledger.powers.get(effect,0))+int(rule.effects[effect]),0,100)
			elif not person.is_empty() and not person.get("dead",false): person[effect] = clampi(int(person.get(effect,0))+int(rule.effects[effect]),0,100)
		if not rule.message.is_empty():
			game._event(rule.message)
			if not person.is_empty(): life.community.remember(person,token,rule.message,0)
