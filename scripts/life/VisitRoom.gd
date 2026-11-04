extends Control
const MATERIALS = preload("res://scripts/visual/MainInteriorMaterials.gd")
const CHARACTER = preload("res://scripts/CharacterVisual.gd")
const BODY_FONT = preload("res://assets/fonts/SourceSans3.tres")
const TITLE_FONT = preload("res://assets/fonts/Cinzel.tres")
var visits
const ACTOR_SCALE := 1.4
const GAIT = preload("res://scripts/visual/CharacterGait.gd")
var player_animation = preload("res://scripts/visual/FounderAnimation.gd").new()
var ready_style := "village"
var ready_furniture: Array = []
var door: Dictionary = {}
var actor_position := Vector2(640,555)
var keeper_position := Vector2(640,350)
var target := Vector2(640,555)
var message := ""
var effect_time := 0.0
var fire_lit := false
var step_clock := 0.0
var frame_clock := 0.0
var facing := 0
var moving := false
var prop_textures: Dictionary = {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 70

func open(config: Dictionary) -> void:
	door = config
	var preset_helper = preload("res://scripts/life/ReadyBuildings.gd")
	var room_id: String = str(config.get("property_id",visits.state.data.region_id+".home_"+str(config.get("resident_id",config.get("owner_id",0)))))
	if config.get("kind")=="shop":
		room_id = str(config.get("room_id",config.get("shop_id","")))
		var business: Dictionary = visits.state.data.businesses.get(str(config.get("shop_id","")),{})
		if not str(business.get("map_site","")).is_empty():
			for site in preload("res://scripts/life/WorldEditor.gd").read_document().get("regions",{}).get(visits.state.data.region_id,[]):
				if str(site.get("id",""))==str(business.map_site): room_id = str(site.get("room_id",room_id))
	ready_style = str(config.get("shop_type",preset_helper.style(room_id)))
	if not preset_helper.catalog().has(ready_style): ready_style = preset_helper.style(room_id)
	var property: Dictionary = visits.state.data.properties.get(room_id,{})
	ready_furniture = property.get("layout",[]).duplicate(true)
	if ready_furniture.is_empty() and config.get("kind")=="shop": ready_furniture = visits.life.interiors.rooms.get(room_id,[]).duplicate(true)
	if ready_furniture.is_empty(): ready_furniture = preset_helper.catalog()[ready_style].items.duplicate(true)
	player_animation.stand()
	facing = 0
	moving = false
	actor_position = Vector2(640,555)
	target = actor_position
	message = "Yürü: WASD / yön tuşları / zemine tıkla · Konuş: E · Çıkış: Esc"
	show()
	queue_redraw()

func preset_shop() -> bool:
	return door.get("kind")=="shop" and str(door.get("shop_type","")) in ["tailor","carpenter","herbalist"]

func draw_ready_furniture() -> void:
	# Floor art precedes furniture; authored order preserves objects on tables.
	for floor_pass in [true,false]:
		for item in ready_furniture:
			var is_floor: bool = preload("res://scripts/life/InteriorObjects.gd").render_layer(item)=="floor"
			if is_floor!=floor_pass: continue
			if item.has("asset"): visits.life.interiors.draw(self,item)
			else: visits.life.visuals.draw_furniture(self,int(item.get("type",7)),Rect2(float(item.x)-55,float(item.y)-45,110,90))

func walkable(at: Vector2) -> bool:
	if not Rect2(205,330,870,245).has_point(at): return false
	if door.get("kind")=="shop" and not preset_shop(): return not Rect2(480,300,320,130).grow(8).has_point(at)
	for item in ready_furniture:
		if not item.get("solid",true): continue
		if item.has("asset"):
			if preload("res://scripts/life/InteriorObjects.gd").render_layer(item)!="object": continue
			if visits.life.interiors.rect(item).grow(10).has_point(at): return false
		elif Rect2(float(item.x)-55,float(item.y)-25,110,50).grow(10).has_point(at): return false
	return true

func _process(delta: float) -> void:
	if not visible: return
	effect_time += delta
	if visits.life.quick.visible or (visits.life.panel!=null and visits.life.panel.visible): return
	var direction := Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	if direction!=Vector2.ZERO: target = actor_position+direction.normalized()*30
	var previous_position := actor_position
	var offset := target-actor_position
	moving = offset.length()>3
	if moving:
		var speed: float = minf(67.5,GAIT.pace("walk",offset,(96.0/128.0)*ACTOR_SCALE/0.65))*GAIT.multiplier()
		var next := actor_position.move_toward(target,speed*clampf(delta,0,0.1))
		if walkable(next): actor_position = next
		else: target = actor_position
		step_clock += delta
		frame_clock += delta
		if step_clock>0.38:
			step_clock = 0
			visits.sound("footstep")
	advance_actor(delta,actor_position-previous_position)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		if event.position.distance_to(keeper_position)<65: visits.use_keeper()
		elif Rect2(570,565,140,55).has_point(event.position): visits.close()
		elif walkable(event.position): target = event.position
		accept_event()

func _input(event: InputEvent) -> void:
	if not visible or visits.life.quick.visible or (visits.life.panel!=null and visits.life.panel.visible): return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE: visits.close()
		elif event.keycode==KEY_E: visits.use_keeper()
		else: return
		get_viewport().set_input_as_handled()

func advance_actor(delta: float, displacement: Vector2) -> void:
	moving = displacement.length_squared()>0.000001
	facing = player_animation.direction(displacement,facing)
	player_animation.travel(delta,displacement,29.59*(96.0/128.0)*ACTOR_SCALE/0.65)

func draw_player() -> void:
	draw_ellipse_shadow(actor_position)
	player_animation.paint(self,actor_position,facing,96.0*ACTOR_SCALE)

func actor(profile: Dictionary, at: Vector2, row: int, frame: int, seated: float = 0.0) -> void:
	# CharacterVisual normalizes each identity; a live Sprite2D can hold a
	# variable-width, eight-direction animation atlas and cannot be cut 4x4.
	draw_ellipse_shadow(at)
	draw_set_transform(at,0,Vector2.ONE*ACTOR_SCALE)
	CHARACTER.paint(self,Vector2.ZERO,profile,int(profile.get("id",0)),row,frame,seated)
	draw_set_transform(Vector2.ZERO)

func draw_ellipse_shadow(at: Vector2) -> void:
	draw_set_transform(at,0,Vector2(1,0.3))
	draw_circle(Vector2.ZERO,22,Color(0,0,0,0.25))
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	draw_rect(Rect2(0,0,1280,720),Color("131a20"))
	var bg: Texture2D = visits.life.visuals.texture_for("room.house")
	if bg!=null: draw_texture_rect(bg,Rect2(165,115,950,500),false)
	else:
		MATERIALS.surface(self,Rect2(165,115,950,500),"wood",Vector2(160,120))
	var ready: Dictionary = preload("res://scripts/life/ReadyBuildings.gd").catalog()[ready_style]
	var material_paths: Dictionary = {"wood":"wood","planks":"wood","parquet":"imported_wood/color","stone":"stone","stonewall":"stone","wall":"wall","plaster":"lime_plaster"}
	MATERIALS.surface(self,Rect2(190,180,900,400),material_paths[ready.floor],Vector2(180,130) if ready.floor!="planks" else Vector2(100,200))
	MATERIALS.surface(self,Rect2(190,115,900,110),material_paths[ready.wall],Vector2(240,110))
	if door.get("kind")!="shop": MATERIALS.surface(self,Rect2(455,365,370,170),"carpet",Vector2(370,170),Color(0.8,0.7,0.6))
	var shop_type := str(door.get("shop_type",str(door.get("shop_id","")).get_slice(".",1)))
	if door.get("kind")=="shop":
		var keeper = visits.seller(str(door.shop_id))
		if keeper!=null and visits.shop_access(str(door.shop_id)).ok and not preset_shop():
			actor(keeper.data,keeper_position,0,0)
		if preset_shop():
			draw_ready_furniture()
			if keeper!=null and visits.shop_access(str(door.shop_id)).ok: actor(keeper.data,keeper_position,0,0)
		else:
			var counter := "grocer_counter"
			if shop_type=="smith":
				counter = "smith_counter"
				shop_prop("forge",Rect2(875,200,190,240))
			elif shop_type=="butcher":
				counter = "butcher_counter"
				shop_prop("butcher_rack",Rect2(225,180,175,210))
			else:
				shop_prop("grocer_shelf",Rect2(225,175,175,220))
				shop_prop("grocer_shelf",Rect2(900,175,165,210))
			shop_prop(counter,Rect2(480,300,320,130))
	else:
		draw_ready_furniture()
	var person = visits.resident(door)
	var present: bool = visits.shop_access(str(door.get("shop_id",""))).ok if door.get("kind")=="shop" else visits.available_home(door)
	if person!=null and present:
		if door.get("kind")!="shop": actor(person.data,keeper_position,0,0)
		draw_string(BODY_FONT,keeper_position+Vector2(-130,-65),(str(person.data.name) if visits.known(person) else "Ev sahibi" if door.get("kind")=="home" else "Dükkân sahibi")+" · E",HORIZONTAL_ALIGNMENT_CENTER,260,18,Color("ffe2ac"))
	if door.get("kind")=="shop":
		for customer in visits.life.shop_customers.room_people(str(door.shop_id)):
			actor(customer.person.data,customer.position,int(customer.facing),int(float(customer.elapsed)*5)%4 if customer.walking else 0)
	draw_player()
	MATERIALS.warmth(self,Vector2(260,250),170,2)
	MATERIALS.warmth(self,Vector2(1010,400),160,2)
	draw_string(TITLE_FONT,Vector2(190,92),visits.door_label(door),HORIZONTAL_ALIGNMENT_LEFT,900,27,Color("f6dfb6"))
	draw_string(BODY_FONT,Vector2(190,660),message,HORIZONTAL_ALIGNMENT_LEFT,940,18,Color("ded0b8"))
	draw_style_box(preload("res://scripts/V08Skin.gd").panel(),Rect2(570,575,140,40))
	draw_string(BODY_FONT,Vector2(580,602),"Çıkış · Esc",HORIZONTAL_ALIGNMENT_CENTER,120,20,Color("f6dfb6"))



func prop(identifier: String, area: Rect2) -> void:
	if not prop_textures.has(identifier): prop_textures[identifier] = load("res://assets/packs/room-kit/"+identifier+".png")
	var image: Texture2D = prop_textures[identifier]
	if image!=null: draw_texture_rect(image,area,false)




func shop_prop(identifier: String, area: Rect2) -> void:
	var key := "shop_"+identifier
	if not prop_textures.has(key): prop_textures[key] = load("res://assets/visual/shops/"+identifier+".png")
	draw_texture_rect(prop_textures[key],area,false)
