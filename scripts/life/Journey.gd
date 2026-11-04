extends Control

const PLACES := {"karakuyu":Vector2(300,900),"sile":Vector2(3300,900),"forest":Vector2(1100,650),"camp":Vector2(1800,1050),"ridge":Vector2(2400,650)}
const NAMES := {"karakuyu":"Karakuyu","sile":"Şile","forest":"Çamlık","camp":"Yolcu kampı","ridge":"Taşlı sırt"}
var life
var hint := "WASD: yürü · E: köye gir / kamp · F5: kaydet"
var elapsed := 0.0
var facing := 0
var moving := false
var encounter := ""
const CHARACTER = preload("res://scripts/CharacterVisual.gd")
const ROOM = preload("res://scripts/life/CaveInterior.gd")
var cave_background: Texture2D
const GRASS = preload("res://assets/visual/materials/grass.png")
const MUD = preload("res://assets/visual/materials/mud.png")
const SITES = {"cave":preload("res://assets/visual/exploration/cave.png"),"dig":preload("res://assets/visual/exploration/dig.png"),"fairy":preload("res://assets/visual/exploration/fairy.png"),"angel":preload("res://assets/visual/exploration/angel.png")}
const WELL = preload("res://assets/visual/props/well.png")
const ROCKS = preload("res://assets/visual/props/quarry.png")
const TREE = preload("res://assets/visual/props/tree.png")
const HOUSE = preload("res://assets/visual/buildings/cottage.png")

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 120
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	hide()

func data() -> Dictionary:
	var root: Dictionary = life.powers.data()
	if not root.has("journey"): root.journey = {"active":false,"x":300.0,"y":900.0,"origin":"karakuyu","visited":[],"walked":0.0}
	return root.journey

func begin() -> Dictionary:
	if life.game.inside_home or life.requests.busy() or life.game.player.position.distance_to(Vector2(1250,1500))>85: return {"ok":false,"reason":"Önce köyün güney çıkışına git."}
	if data().active: return {"ok":false,"reason":"Zaten yoldasın."}
	life.road_party.begin()
	life.close()
	life.quick.hide()
	life.calls.cancel()
	life.exploration.cave().inside = false
	encounter = ""
	data().merge({"active":true,"x":PLACES[life.state.data.region_id].x,"y":PLACES[life.state.data.region_id].y,"origin":life.state.data.region_id},true)
	show()
	return {"ok":true,"reason":"Yola çıktın. Kamp ve köy işaretlerine yaklaş; E ile etkileş. "+life.travel_conditions.lines()[0]}

func arrive(region: String) -> Dictionary:
	if life.exploration.cave().inside: return {"ok":false,"reason":"Önce mağaradan çık."}
	if not data().active or region not in ["karakuyu","sile"] or Vector2(data().x,data().y).distance_to(PLACES[region])>75: return {"ok":false,"reason":"Önce köyün girişine ulaş."}
	life.road_party.arrive(region)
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
	var location: Dictionary = life.exploration.cave() if life.exploration.cave().inside else data()
	var previous := Vector2(location.x,location.y)
	var motion: Vector2 = direction.limit_length()*260*preload("res://scripts/visual/CharacterGait.gd").multiplier()*life.travel_conditions.pace()*life.requests.movement_multiplier(life.exploration.data().player)*clampf(delta,0,0.1)
	var at: Vector2 = ROOM.move(previous,motion) if life.exploration.cave().inside else (previous+motion).clamp(Vector2(80,120),Vector2(3520,1680))
	location.x = at.x
	location.y = at.y
	data().walked = float(data().get("walked",0))+previous.distance_to(at)
	while float(data().walked)>=100:
		data().walked -= 100
		life.game._advance_time(5.0/life.travel_conditions.pace())
		if life.game.game_over: break

func interact() -> void:
	encounter = ""
	if life.exploration.cave().inside:
		var at := Vector2(life.exploration.cave().x,life.exploration.cave().y)
		if at.distance_to(ROOM.ENTRY)<=65:
			hint = life.exploration.exit_cave().reason
		elif life.exploration.near("cave"):
			var response: Dictionary = life.exploration.inspect("cave")
			hint = response.reason
			if response.ok: encounter = "cave"
		else: hint = "Mührü incelemek için kuzeye, çıkmak için güneydeki girişe yürü."
		return
	if Vector2(data().x,data().y).distance_to(life.exploration.SITES.cave)<=75:
		hint = life.exploration.enter_cave().reason
		return
	for site in life.exploration.SITES:
		if life.exploration.near(site):
			var response: Dictionary = life.exploration.inspect(site)
			hint = response.reason
			if response.ok: encounter = site
			return
	for id in life.road_discoveries.PLACES:
		if life.road_discoveries.near(id):
			hint=life.road_discoveries.inspect(id)
			encounter="road:"+id
			return
	for identifier in PLACES:
		if Vector2(data().x,data().y).distance_to(PLACES[identifier])>75: continue
		if identifier in ["karakuyu","sile"]:
			hint = arrive(identifier).reason
		elif identifier=="camp":
			life.needs.initialize()
			life.state.data.needs.player.thirst = maxf(0,float(life.state.data.needs.player.thirst)-25)
			life.game._advance_time(15)
			hint = "Kamp çeşmesinde su içtin; 15 dakika geçti. Yiyeceğini çantandan kullan."+life.road_party.rest()
		else:
			if identifier not in data().visited: data().visited.append(identifier)
			hint = life.exploration.discover(identifier)
		return
	hint = "Bir köy, kamp veya keşif noktasına yaklaş."

func _process(delta: float) -> void:
	if life==null: return
	if life.game.game_over:
		data().active = false
		life.exploration.cave().inside = false
	visible = data().active
	if not visible: return
	life.requests.expire(life.exploration.data().player,life.state.now())
	elapsed += delta
	step(Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W))),delta)
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or not event.pressed or event.echo: return
	if event.keycode==KEY_E: interact()
	elif event.keycode in [KEY_2,KEY_3,KEY_4] and not encounter.is_empty():
		if encounter.begins_with("road:"):
			hint=life.road_discoveries.choose(encounter.trim_prefix("road:"),int(event.keycode)-KEY_0).reason
		else: hint = life.exploration.choose(encounter,int(event.keycode)-KEY_0).reason
	elif event.keycode==KEY_F5: life.game._save_game(); hint = "Yolculuk kaydedildi."
	elif event.keycode==KEY_1: hint = life.needs.consume("food.bread").reason
	elif event.keycode==KEY_ESCAPE: hint = "Yolculuğu bitirmek için köy girişine ulaş. F5 ile yolda kaydedebilirsin."
	get_viewport().set_input_as_handled()

func _draw() -> void:
	if life==null: return
	if life.exploration.cave().inside:
		draw_cave()
		return
	var center := Vector2(data().x,data().y)
	var camera := size/2-center
	draw_texture_rect_region(GRASS,Rect2(Vector2.ZERO,size),Rect2((center-size/2)*3.2,size*3.2))
	draw_texture_rect_region(MUD,Rect2(Vector2(0,850)+camera,Vector2(3600,100)),Rect2(0,0,14400,400))
	for index in range(160):
		var point := Vector2(100+(index*157)%3400,160+(index*97)%1450)
		if absf(point.y-900)<100: continue
		var near_site := false
		for at in life.exploration.SITES.values():
			if point.distance_to(at)<180: near_site = true
		for at in life.road_discoveries.PLACES.values():
			if point.distance_to(at)<160: near_site = true
		for at in PLACES.values():
			if point.distance_to(at)<130: near_site = true
		if near_site: continue
		var tree_rect := Rect2(point+camera-Vector2(65,145),Vector2(130,165))
		if tree_rect.intersects(Rect2(Vector2.ZERO,size)): draw_texture_rect(TREE,tree_rect,false)
	for identifier in PLACES:
		var at: Vector2 = PLACES[identifier]+camera
		if identifier in ["karakuyu","sile"]:
			draw_texture_rect(HOUSE,Rect2(at-Vector2(120,180),Vector2(240,200)),false)
		else:
			var landmark: Texture2D = WELL if identifier=="camp" else (TREE if identifier=="forest" else ROCKS)
			draw_texture_rect(landmark,Rect2(at-Vector2(75,105),Vector2(150,120)),false)
		draw_string(ThemeDB.fallback_font,at+Vector2(-35,48),NAMES[identifier],HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("fff0c7"))

	for site in life.exploration.SITES:
		var marker: Vector2 = life.exploration.SITES[site]+camera
		var dimensions := Vector2(240,230) if site=="cave" else (Vector2(180,200) if site=="angel" else Vector2(220,190))
		var sprite_rect := Rect2(marker-Vector2(dimensions.x/2,dimensions.y-35),dimensions)
		draw_texture_rect(SITES[site],sprite_rect,false)
		draw_string(ThemeDB.fallback_font,marker+Vector2(-60,50),life.exploration.NAMES[site],HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("fff0c7"))
	for id in life.road_discoveries.PLACES:
		var at: Vector2 = life.road_discoveries.PLACES[id]+camera
		draw_texture_rect(HOUSE if id=="cabin" else ROCKS,Rect2(at-Vector2(65,100),Vector2(130,120)),false)
		draw_string(ThemeDB.fallback_font,at+Vector2(-70,48),life.road_discoveries.NAMES[id],HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("fff0c7"))
	var frame := int(elapsed*8)%4 if moving else 0
	life.road_party.paint(self,size/2,moving,facing,elapsed)
	CHARACTER.paint(self,size/2,{},0,facing,frame)
	draw_rect(Rect2(0,0,size.x,100),Color("111a20"))
	draw_string(ThemeDB.fallback_font,Vector2(25,30),"DİYAR YOLU · Karakuyu — Şile",HORIZONTAL_ALIGNMENT_LEFT,-1,22,Color("e6c786"))
	draw_string(ThemeDB.fallback_font,Vector2(25,60),hint,HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color.WHITE)
	draw_string(ThemeDB.fallback_font,Vector2(25,87),"WASD yürü · E etkileş · 1 ekmek ye · F5 kaydet · Açlık %d / Susuzluk %d" % [life.state.data.needs.player.hunger,life.state.data.needs.player.thirst],HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("cebfa6"))

	var map_origin := Vector2(size.x-230,size.y-135)
	draw_rect(Rect2(map_origin,Vector2(215,120)),Color("182322"))
	draw_line(map_origin+Vector2(5,60),map_origin+Vector2(210,60),Color("927953"),3)
	for place in PLACES:
		draw_circle(map_origin+PLACES[place]*Vector2(0.06,0.065),3,Color("adcf9a"))
	for site in life.exploration.SITES:
		var unlocked: bool = site=="fairy" or (site=="cave" and "cave_map" in life.exploration.data().clues) or (site=="dig" and "treasure_map" in life.exploration.data().clues) or (site=="angel" and "angel_mark" in life.exploration.data().clues)
		if unlocked: draw_circle(map_origin+life.exploration.SITES[site]*Vector2(0.06,0.065),4,Color("e6bc71"))
	draw_circle(map_origin+center*Vector2(0.06,0.065),4,Color.WHITE)
	draw_string(ThemeDB.fallback_font,map_origin+Vector2(5,-8),"HARİTA · %d, %d" % [center.x,center.y],HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color.WHITE)
	var status_x := 24.0
	for status in life.requests.status_details(life.exploration.data().player):
		var icon: Texture2D = preload("res://scripts/life/StatusEffectsIcons.gd").texture(status.id)
		draw_texture_rect(icon,Rect2(status_x,size.y-54,32,32),false)
		draw_string(ThemeDB.fallback_font,Vector2(status_x+40,size.y-30),"%s %d · %s" % [status.name,status.severity,status.duration_text],HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("f2d18a"))
		status_x += 265

func draw_cave() -> void:
	if cave_background==null: cave_background = load("res://assets/visual/exploration/cave_interior.png")
	var available := Vector2(size.x,maxf(1,size.y-100))
	var scale_factor := minf(available.x/ROOM.SIZE.x,available.y/ROOM.SIZE.y)
	var offset := Vector2(0,100)+(available-ROOM.SIZE*scale_factor)/2
	draw_rect(Rect2(Vector2.ZERO,size),Color("070a0e"))
	draw_set_transform(offset,0,Vector2.ONE*scale_factor)
	draw_texture_rect(cave_background,Rect2(Vector2.ZERO,ROOM.SIZE),false)
	var room: Dictionary = life.exploration.cave()
	var at := Vector2(room.x,room.y)
	draw_set_transform(offset+at*scale_factor,0,Vector2(scale_factor,scale_factor*0.3))
	draw_circle(Vector2.ZERO,17,Color(0,0,0,0.45))
	draw_set_transform(offset,0,Vector2.ONE*scale_factor)
	CHARACTER.paint(self,at,{},0,facing,int(elapsed*8)%4 if moving else 0)
	var target: Vector2 = ROOM.SEAL if at.distance_to(ROOM.SEAL)<100 else ROOM.ENTRY
	if at.distance_to(target)<100:
		draw_string(ThemeDB.fallback_font,target+Vector2(-45,30),"E · Mührü incele" if target==ROOM.SEAL else "E · Dışarı çık",HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("f3dca5"))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(0,0,size.x,98),Color(0.035,0.045,0.065,0.94))
	draw_string(ThemeDB.fallback_font,Vector2(24,28),"FISILTI MAĞARASI",HORIZONTAL_ALIGNMENT_LEFT,-1,22,Color("e6c786"))
	draw_string(ThemeDB.fallback_font,Vector2(24,55),hint,HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color.WHITE)
	draw_string(ThemeDB.fallback_font,Vector2(24,80),"WASD yürü · E incele / çık · F5 kaydet · 1 ekmek ye",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("cebfa6"))
