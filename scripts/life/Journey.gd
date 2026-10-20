extends Control

const PLACES := {"karakuyu":Vector2(300,900),"sile":Vector2(3300,900),"forest":Vector2(1100,650),"camp":Vector2(1800,1050),"ridge":Vector2(2400,650)}
const NAMES := {"karakuyu":"Karakuyu","sile":"Şile","forest":"Çamlık","camp":"Yolcu kampı","ridge":"Taşlı sırt"}
var life
var hint := "WASD: yürü · E: köye gir / kamp · F5: kaydet"
var elapsed := 0.0
var facing := 0
var moving := false
const AVATAR = preload("res://assets/characters/kurucu.png")
const TREE = preload("res://assets/objects/tree_0.png")
const HOUSE = preload("res://assets/objects/house_0.png")

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 120
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hide()

func data() -> Dictionary:
	var root: Dictionary = life.powers.data()
	if not root.has("journey"): root.journey = {"active":false,"x":300.0,"y":900.0,"origin":"karakuyu","visited":[],"walked":0.0}
	return root.journey

func begin() -> Dictionary:
	if life.game.inside_home or life.requests.busy() or life.game.player.position.distance_to(Vector2(1250,1500))>85: return {"ok":false,"reason":"Önce köyün güney çıkışına git."}
	if data().active: return {"ok":false,"reason":"Zaten yoldasın."}
	life.close()
	life.quick.hide()
	life.calls.cancel()
	data().merge({"active":true,"x":PLACES[life.state.data.region_id].x,"y":PLACES[life.state.data.region_id].y,"origin":life.state.data.region_id},true)
	show()
	return {"ok":true,"reason":"Yola çıktın. Kamp ve köy işaretlerine yaklaş; E ile etkileş."}

func arrive(region: String) -> Dictionary:
	if not data().active or region not in ["karakuyu","sile"] or Vector2(data().x,data().y).distance_to(PLACES[region])>75: return {"ok":false,"reason":"Önce köyün girişine ulaş."}
	data().active = false
	hide()
	life.regions.capture_current()
	if region!=life.state.data.region_id: life.regions.load_region(region)
	life.game.player.position = Vector2(1250,1460)
	return {"ok":true,"reason":NAMES[region]+" köyüne vardın."}

func step(direction: Vector2, delta: float) -> void:
	if not data().active or life.game.game_over: return
	moving = direction.length_squared()>0
	if moving:
		if absf(direction.x)>absf(direction.y): facing = 2 if direction.x>0 else 1
		else: facing = 0 if direction.y>0 else 3
	var previous := Vector2(data().x,data().y)
	var at := (previous+direction.limit_length()*260*clampf(delta,0,0.1)).clamp(Vector2(80,120),Vector2(3520,1680))
	data().x = at.x
	data().y = at.y
	data().walked = float(data().get("walked",0))+previous.distance_to(at)
	while float(data().walked)>=100:
		data().walked -= 100
		life.game._advance_time(5)
		if life.game.game_over: break

func interact() -> void:
	for identifier in PLACES:
		if Vector2(data().x,data().y).distance_to(PLACES[identifier])>75: continue
		if identifier in ["karakuyu","sile"]:
			hint = arrive(identifier).reason
		elif identifier=="camp":
			life.needs.initialize()
			life.state.data.needs.player.thirst = maxf(0,float(life.state.data.needs.player.thirst)-25)
			life.game._advance_time(15)
			hint = "Kamp çeşmesinde su içtin; 15 dakika geçti. Yiyeceğini çantandan kullan."
		else:
			if identifier not in data().visited: data().visited.append(identifier)
			hint = NAMES[identifier]+" keşfedildi."
		return
	hint = "Bir köy, kamp veya keşif noktasına yaklaş."

func _process(delta: float) -> void:
	if life==null: return
	if life.game.game_over: data().active = false
	visible = data().active
	if not visible: return
	elapsed += delta
	step(Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W))),delta)
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or not event.pressed or event.echo: return
	if event.keycode==KEY_E: interact()
	elif event.keycode==KEY_F5: life.game._save_game(); hint = "Yolculuk kaydedildi."
	elif event.keycode==KEY_1: hint = life.needs.consume("food.bread").reason
	elif event.keycode==KEY_ESCAPE: hint = "Yolculuğu bitirmek için köy girişine ulaş. F5 ile yolda kaydedebilirsin."
	get_viewport().set_input_as_handled()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("535b3d"))
	var center := Vector2(data().x,data().y)
	var camera := size/2-center
	draw_rect(Rect2(Vector2(0,850)+camera,Vector2(3600,100)),Color("927953"))
	for index in range(1600):
		var grass := Vector2((index*163)%3600,(index*79)%1800)
		if absf(grass.y-900)<60: continue
		draw_line(grass+camera,grass+camera+Vector2(2,-5),Color("68704a"),2)
	for index in range(160):
		var point := Vector2(100+(index*157)%3400,160+(index*97)%1450)
		if absf(point.y-900)<100: continue
		draw_texture_rect(TREE,Rect2(point+camera-Vector2(40,80),Vector2(80,100)),false)
	for identifier in PLACES:
		var at: Vector2 = PLACES[identifier]+camera
		if identifier in ["karakuyu","sile"]:
			draw_texture_rect(HOUSE,Rect2(at-Vector2(70,125),Vector2(140,130)),false)
		else:
			draw_rect(Rect2(at-Vector2(20,20),Vector2(40,40)),Color("708777"))
		draw_string(ThemeDB.fallback_font,at+Vector2(-35,48),NAMES[identifier],HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("fff0c7"))
	var frame := int(elapsed*8)%4 if moving else 0
	var cell := Vector2(AVATAR.get_size())/4
	draw_texture_rect_region(AVATAR,Rect2(size/2-Vector2(24,42),Vector2(48,48)),Rect2(Vector2(frame,facing)*cell,cell))
	draw_rect(Rect2(0,0,size.x,100),Color("111a20"))
	draw_string(ThemeDB.fallback_font,Vector2(25,30),"DİYAR YOLU · 3600 × 1800 · Karakuyu — Şile",HORIZONTAL_ALIGNMENT_LEFT,-1,22,Color("e6c786"))
	draw_string(ThemeDB.fallback_font,Vector2(25,60),hint,HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color.WHITE)
	draw_string(ThemeDB.fallback_font,Vector2(25,87),"WASD yürü · E etkileş · 1 ekmek ye · F5 kaydet · Açlık %d / Susuzluk %d" % [life.state.data.needs.player.hunger,life.state.data.needs.player.thirst],HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("cebfa6"))
