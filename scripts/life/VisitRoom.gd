extends Control
const MATERIALS = preload("res://scripts/visual/MainInteriorMaterials.gd")
const CHARACTER = preload("res://scripts/CharacterVisual.gd")
const BODY_FONT = preload("res://assets/fonts/SourceSans3.tres")
const TITLE_FONT = preload("res://assets/fonts/Cinzel.tres")
var visits
var door: Dictionary = {}
var actor_position := Vector2(640,555)
var keeper_position := Vector2(640,350)
var target := Vector2(640,555)
var message := ""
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
	actor_position = Vector2(640,555)
	target = actor_position
	message = "Yürü: WASD / yön tuşları / zemine tıkla · Konuş: E · Çıkış: Esc"
	show()
	queue_redraw()

func walkable(at: Vector2) -> bool:
	return Rect2(205,330,870,245).has_point(at) and (door.get("kind")!="shop" or not Rect2(480,300,320,130).grow(8).has_point(at)) and not Rect2(220,375,170,100).grow(16).has_point(at) and not Rect2(905,375,130,110).grow(16).has_point(at)

func _process(delta: float) -> void:
	if not visible: return
	if visits.life.quick.visible or (visits.life.panel!=null and visits.life.panel.visible): return
	var direction := Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	if direction!=Vector2.ZERO: target = actor_position+direction.normalized()*30
	var offset := target-actor_position
	moving = offset.length()>3
	if moving:
		var next := actor_position.move_toward(target,145*delta)
		if walkable(next): actor_position = next
		else: target = actor_position
		facing = (2 if offset.x>0 else 1) if absf(offset.x)>absf(offset.y) else (0 if offset.y>0 else 3)
		step_clock += delta
		frame_clock += delta
		if step_clock>0.38:
			step_clock = 0
			visits.sound("footstep")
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

func actor(texture: Texture2D, at: Vector2, row: int, frame: int) -> void:
	var cell := Vector2(texture.get_width()/4.0,texture.get_height()/4.0)
	draw_ellipse_shadow(at)
	draw_texture_rect_region(texture,Rect2(at-Vector2(32,60),Vector2(64,64)),Rect2(Vector2(frame,row)*cell,cell))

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
	MATERIALS.surface(self,Rect2(190,180,900,400),"wood",Vector2(150,100))
	MATERIALS.surface(self,Rect2(190,145,900,110),"wall",Vector2(160,110))
	if door.get("kind")!="shop": MATERIALS.surface(self,Rect2(455,365,370,170),"carpet",Vector2(370,170),Color(0.8,0.7,0.6))
	var visuals = visits.life.visuals
	var shop_type := str(door.get("shop_type",str(door.get("shop_id","")).get_slice(".",1)))
	if door.get("kind")=="shop":
		var keeper = visits.resident(door)
		if keeper!=null and visits.shop_access(str(door.shop_id)).ok:
			actor(keeper.sprite.texture,keeper_position,0,0)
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
		visuals.draw_furniture(self,6,Rect2(230,200,160,120))
		visuals.draw_furniture(self,5,Rect2(920,205,130,110))
		visuals.draw_furniture(self,3,Rect2(220,375,170,100))
		visuals.draw_furniture(self,4,Rect2(905,375,130,110))
		visuals.draw_furniture(self,0,Rect2(430,185,220,130))
	var person = visits.resident(door)
	var present: bool = visits.shop_access(str(door.get("shop_id",""))).ok if door.get("kind")=="shop" else visits.available_home(door)
	if person!=null and present:
		if door.get("kind")!="shop": actor(person.sprite.texture,keeper_position,0,0)
		draw_string(BODY_FONT,keeper_position+Vector2(-130,-65),(str(person.data.name) if visits.known(person) else "Ev sahibi" if door.get("kind")=="home" else "Dükkân sahibi")+" · E",HORIZONTAL_ALIGNMENT_CENTER,260,18,Color("ffe2ac"))
	actor(visits.game.player.sprite.texture if visits.game.player.sprite.texture!=null else CHARACTER.texture(),actor_position,facing,int(frame_clock*8)%4 if moving else 0)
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
