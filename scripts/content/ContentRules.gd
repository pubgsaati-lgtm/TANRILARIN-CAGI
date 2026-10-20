extends RefCounted

var game
var catalog
var inventory: Dictionary = {}
var unlocked: Dictionary = {}
var vision: String = ""

func setup(owner_game, content_catalog) -> void:
	game = owner_game
	catalog = content_catalog

func amount(resource: String) -> int:
	return int(game.get(resource)) if resource in catalog.RESOURCES else int(inventory.get(resource,0))

func set_amount(resource: String, value: int) -> void:
	value = clampi(value,0,1000000)
	if resource in catalog.RESOURCES:
		game.set(resource,value)
	else:
		inventory[resource] = value

func totals(costs: Array) -> Dictionary:
	var result: Dictionary = {}
	for cost in costs:
		result[cost.resource] = int(result.get(cost.resource,0))+int(cost.amount)
	return result

func can_pay(costs: Array) -> bool:
	if not catalog.validate_costs(costs).is_empty(): return false
	var combined: Dictionary = totals(costs)
	for resource in combined:
		if amount(resource) < combined[resource]: return false
	return true

func pay(costs: Array) -> bool:
	if not can_pay(costs): return false
	var combined: Dictionary = totals(costs)
	for resource in combined:
		set_amount(resource,amount(resource)-int(combined[resource]))
	return true

func validate_conditions(conditions: Array, context: Dictionary) -> Dictionary:
	var reason: String = catalog.validate_conditions(conditions)
	if not reason.is_empty(): return {"ok":false,"reason":reason}
	for condition in conditions:
		var valid: bool = true
		match condition.type:
			"season": valid = game._season() == condition.value
			"place": valid = context.get("place","") == condition.value
			"participants": valid = context.get("participants",[]).size() >= condition.min
			"hour":
				var hour: int = int(game._absolute_minutes()/60.0)%24
				valid = (hour >= condition.min and hour <= condition.max) if condition.min <= condition.max else (hour >= condition.min or hour <= condition.max)
			"weather":
				var value: float = float(game.climate.get(condition.axis))
				valid = value >= condition.min and value <= condition.max
		if not valid: return {"ok":false,"reason":"Koşul sağlanmıyor: "+preload("res://scripts/content/PlayerWords.gd").condition(condition)}
	return {"ok":true,"reason":""}

func apply_effects(effects: Array, context: Dictionary) -> bool:
	if not catalog.validate_effects(effects).is_empty(): return false
	for effect_index in range(effects.size()):
		var effect: Dictionary = effects[effect_index]
		match effect.type:
			"resource": set_amount(effect.resource,amount(effect.resource)+int(effect.amount))
			"fame": game.fame = clampi(game.fame+int(effect.amount),0,100)
			"respect": game.respect = clampi(game.respect+int(effect.amount),0,100)
			"unlock": unlocked[effect.id] = true
			"vision":
				vision = effect.text
				game._event("GÖRÜM: "+vision)
				game._toast("GÖRÜM: "+vision,7.0)
				game.v07_fx.call("emit_spell",game.player.position,24)
			"memory":
				for npc in game.villagers:
					if bool(npc.data.get("follower",false)) and not bool(npc.data.get("dead",false)):
						game.society.remember(npc,"ritual",effect.text,int(effect.amount),"content:%s:%d" % [str(context.get("id",game._absolute_minutes())),effect_index],false)
	return true

func available(entry: Dictionary) -> bool:
	return not entry.get("locked",false) or unlocked.get(entry.get("source_id",entry.get("id","")),false)
