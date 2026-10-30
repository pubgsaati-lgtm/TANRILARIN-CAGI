extends "res://scripts/life/LifeService.gd"
const ASSETS := {"microphone":"res://assets/packs/broadcast/microphone.png","speaker":"res://assets/packs/broadcast/speaker.png"}
func move_microphone() -> Dictionary:
	if not game.inside_home or not life.community.installed("microphone"): return result(false,"Önce bu mekâna mikrofon kur.")
	var property: Dictionary = state.data.properties.get(life.home_id,{})
	if -1 not in property.get("owners",[]): return result(false,"Yerleştirme için mülk sahibi olmalısın.")
	property.broadcast_microphone = {"x":game.v07_home.actor_position.x+28,"y":game.v07_home.actor_position.y}
	game.v07_home.queue_redraw()
	return result(true,"Mikrofon yanına yerleştirildi.")
func draw(canvas: CanvasItem) -> void:
	var property: Dictionary = state.data.properties.get(life.home_id,{})
	for kind in ASSETS:
		if not life.community.installed(kind): continue
		var path: String = ASSETS[kind]
		life.visuals.entries["broadcast:"+kind] = {"world":{"path":path}}
		var texture: Texture2D = life.visuals.texture_for("broadcast:"+kind)
		if texture==null: continue
		var at := Vector2(750,420) if kind=="microphone" else Vector2(700,590)
		if kind=="microphone": at = point(property.get("broadcast_microphone",{"x":750,"y":420}))
		var dimensions := Vector2(48,95) if kind=="microphone" else Vector2(65,65)
		canvas.draw_texture_rect(texture,Rect2(at-Vector2(dimensions.x/2,dimensions.y),dimensions),false)

func microphone_near() -> bool:
	if not game.inside_home or not life.community.installed("microphone"): return false
	var property: Dictionary = state.data.properties.get(life.home_id,{})
	return game.v07_home.actor_position.distance_to(point(property.get("broadcast_microphone",{"x":750,"y":420})))<=100
