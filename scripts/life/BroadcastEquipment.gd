extends "res://scripts/life/LifeService.gd"
var moving := ""
var show_range := false
var preview_mode := "normal"
var preview_volume := 50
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
		else: at = point(property.get("broadcast_speaker",{"x":700,"y":590}))
		if moving==kind: at = canvas.get_local_mouse_position()
		var dimensions := Vector2(48,95) if kind=="microphone" else Vector2(65,65)
		canvas.draw_texture_rect(texture,Rect2(at-Vector2(dimensions.x/2,dimensions.y),dimensions),false,Color.WHITE if enabled(kind) else Color(0.45,0.45,0.45))
		if show_range or moving==kind: canvas.draw_string(ThemeDB.fallback_font,at+Vector2(-25,14),"Açık" if enabled(kind) else "Kapalı",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("efd6a0"))
	if show_range:
		var radius: float = indoor_radius(preview_mode,preview_volume)
		canvas.draw_arc(indoor_source(preview_mode),radius,0,TAU,80,Color(0.3,0.9,0.7,0.6),2)


func microphone_near() -> bool:
	if not game.inside_home or not life.community.installed("microphone"): return false
	var property: Dictionary = state.data.properties.get(life.home_id,{})
	return game.v07_home.actor_position.distance_to(point(property.get("broadcast_microphone",{"x":750,"y":420})))<=100

func enabled(kind: String) -> bool:
	return life.community.installed(kind) and state.data.properties.get(life.home_id,{}).get("broadcast_power",{}).get(kind,true)
func set_enabled(kind: String, on: bool) -> Dictionary:
	var property: Dictionary = state.data.properties.get(life.home_id,{})
	if not game.inside_home or -1 not in property.get("owners",[]) or not life.community.installed(kind): return result(false,"Sahibi olduğun mekândaki kurulu cihazı seç.")
	if not property.has("broadcast_power"): property.broadcast_power = {}
	property.broadcast_power[kind] = on
	if not on: life.voice.stop()
	game.v07_home.queue_redraw()
	return result(true,"Cihaz açıldı." if on else "Cihaz kapatıldı.")
func begin_move(kind: String) -> Dictionary:
	if kind not in ASSETS or not game.inside_home or not life.community.installed(kind) or -1 not in state.data.properties.get(life.home_id,{}).get("owners",[]): return result(false,"Kurulu ve sana ait cihazı seç.")
	moving = kind
	life.conversation_panel.hide()
	return result(true,"Cihazın yerini tıklayarak seç; Esc iptal eder.")
func input(event: InputEvent) -> bool:
	if moving.is_empty(): return false
	if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE: moving=""; return true
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var at: Vector2 = game.v07_home.get_local_mouse_position()
		if not game.v07_home.walkable(at) or at.distance_to(game.v07_home.ENTRY)<35: game._toast("Geçişi kapatmayan, yürünebilir bir yer seç."); return true
		state.data.properties[life.home_id]["broadcast_"+moving] = {"x":at.x,"y":at.y}
		moving = ""
		life.conversation_panel.open_chat()
		return true
	return event is InputEventKey
static func indoor_radius(mode: String, volume: int) -> float:
	return (800.0 if mode=="normal" else 1600.0)*clampf(float(volume)/100.0,0,1)
func audible(mode: String) -> bool:
	if mode=="normal": return true
	if mode=="speaker": return enabled("microphone") and enabled("speaker")
	return mode=="megaphone" and enabled("megaphone")

func indoor_source(mode: String) -> Vector2:
	if mode=="speaker": return point(state.data.properties.get(life.home_id,{}).get("broadcast_speaker",{"x":700,"y":590}))
	return game.v07_home.actor_position
