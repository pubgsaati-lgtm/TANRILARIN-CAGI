extends "res://scripts/life/LifeService.gd"

func initialize() -> void:
	if not state.data.needs.has("player"):
		state.data.needs.player = {"hunger":0.0,"thirst":0.0,"damage":0.0,"last_at":state.now()}

func advance(from: float, to: float) -> void:
	initialize()
	var needs: Dictionary = state.data.needs.player
	var start := maxf(from,float(needs.last_at))
	if to <= start: return
	var hours := (to-start)/60.0
	for field in ["hunger","thirst"]:
		var rate := 2.0 if field == "hunger" else 3.0
		var old := float(needs[field])
		var exposed := maxf(0,hours-maxf(0,100.0-old)/rate)
		needs.damage += exposed*rate
		needs[field] = clampf(old+hours*rate,0,100)
	var damage := int(needs.damage)
	needs.damage -= damage
	game.player_hp = maxi(0,game.player_hp-damage)
	needs.last_at = to
	if game.player_hp == 0:
		game.game_over = true
		game.player.sermon_locked = true
		game._v07_update_death_screen()

func consume(item_id: String) -> Dictionary:
	var item: Dictionary = catalog.entries.get(item_id,{})
	if game.game_over or life.economy.count(item_id) < 1 or not item.has("nutrition"): return result(false,"Tüketilebilir eşya yok.")
	initialize()
	var changed := false
	for field in item.nutrition:
		if state.data.needs.player.get(field,0) > 0: changed = true
	if not changed: return result(false,"Şu an tok ve susuz değilsin.")
	game.omens.rules.set_amount(item_id,life.economy.count(item_id)-1)
	life.doctrine.event("consume",null,item_id)
	for field in item.nutrition:
		state.data.needs.player[field] = maxf(0,float(state.data.needs.player[field])-float(item.nutrition[field]))
	if item_id in ["food.water","food.milk"]:
		var animation=game.v07_home.founder_animation if game.inside_home else game.player.founder_animation
		animation.react("drink")
	return result(true,"Tükettin: "+str(item.name))

func cook(recipe_id: String, property_id: String) -> Dictionary:
	var recipe: Dictionary = catalog.entries.get(recipe_id,{})
	if recipe.get("kind") != "recipe" or not game.inside_home or not life.visits.active_id.is_empty() or not game.fire_lit or life.home_id != property_id or busy(): return result(false,"Evde yanan ocak gerekiyor.")
	if not game.v07_home.furniture.any(func(item): return int(item.type)==4): return result(false,"Evde ocak bulunmuyor.")
	if game.wood<1: return result(false,"Pişirme için 1 odun gerekiyor.")
	if life.economy.count(recipe.output) >= 1000000: return result(false,"Envanter dolu.")
	var payment: Dictionary = life.storage.consume(recipe.inputs,property_id)
	if not payment.ok: return payment
	game.wood -= 1
	var cooking_time := float(recipe.minutes)
	if life.community.has_role("cook",state.data.region_id): cooking_time *= 0.8
	game._advance_time(cooking_time)
	if game.game_over or not game.inside_home or not game.fire_lit or life.home_id!=property_id: return result(false,"Pişirme kesildi; yemek tamamlanmadı.")
	game.omens.rules.set_amount(recipe.output,life.economy.count(recipe.output)+1)
	return result(true,"Yemek hazır.")
