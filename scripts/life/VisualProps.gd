extends "res://scripts/life/LifeService.gd"
func items() -> Array:
	var property: Dictionary = state.data.properties.get(life.home_id,{})
	if property.is_empty(): return []
	if not property.has("visual_items"): property.visual_items = []
	return property.visual_items

func place(identifier: String) -> Dictionary:
	var property: Dictionary = state.data.properties.get(life.home_id,{})
	if not game.inside_home or -1 not in property.get("owners",[]) or busy() or life.visuals.texture_for(identifier)==null or life.economy.count(identifier)<1: return result(false,"Kendi evinde, çantanda bulunan ve dünya görseli atanmış eşya gerekli.")
	if items().size()>=100: return result(false,"Bir odaya en fazla 100 dekor yerleştirilebilir.")
	var at: Vector2 = game.v07_home.actor_position+Vector2(55,0)
	if not game.v07_home.walkable(at): return result(false,"Sağında boş yer aç.")
	for item in items():
		if Vector2(item.x,item.y).distance_to(at)<40: return result(false,"Yer dolu.")
	game.omens.rules.set_amount(identifier,life.economy.count(identifier)-1)
	items().append({"item":identifier,"x":at.x,"y":at.y})
	game.v07_home.queue_redraw()
	return result(true,"Eşya yerleştirildi. Yanında E ile çantaya alabilirsin; dekor yeni bir kullanım mekaniği eklemez.")

func pickup() -> bool:
	var property: Dictionary = state.data.properties.get(life.home_id,{})
	if -1 not in property.get("owners",[]): return false
	for item in items():
		if game.v07_home.actor_position.distance_to(Vector2(item.x,item.y))>45: continue
		if life.economy.count(item.item)>=1000000: return false
		game.omens.rules.set_amount(item.item,life.economy.count(item.item)+1)
		items().erase(item)
		game.v07_home.queue_redraw()
		return true
	return false

func draw(canvas: CanvasItem) -> void:
	for item in items():
		var texture: Texture2D = life.visuals.texture_for(item.item)
		if texture==null: continue
		var entry: Dictionary = life.visuals.entries.get(item.item,{})
		var dimensions := Vector2(entry.get("width",48),entry.get("height",48))
		canvas.draw_texture_rect(texture,Rect2(Vector2(item.x,item.y)-Vector2(dimensions.x/2,dimensions.y),dimensions),false)
