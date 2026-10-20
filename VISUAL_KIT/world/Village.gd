extends Node2D
## Composable display-only world; contains no economy, NPC AI or saves.
const SURFACE = preload("res://VISUAL_KIT/shaders/surface.gdshader")
var climate: Node
var actors: Node2D
var doors: Array[Dictionary] = []
var floor_materials: Array[ShaderMaterial] = []
const BUILDINGS := [
	["inn","Kandil Hanı",Vector2(-590,-70),500.0],
	["chapel","Eski Kilise",Vector2(0,-220),400.0],
	["lodge","Küllerin Dergâhı",Vector2(590,-40),520.0],
	["cottage","Dokumacının Evi",Vector2(-690,480),430.0],
	["merchant","Tüccarın Evi",Vector2(0,690),440.0],
	["forge","Demirci Ocağı",Vector2(690,470),450.0]
]

func _ready() -> void:
	actors=Node2D.new()
	actors.name="Actors"
	actors.y_sort_enabled=true
	add_child(actors)
	_plane("grass",Vector2.ZERO,Vector2(1900,1200),-30)
	_plane("mud",Vector2.ZERO,Vector2(1400,850),-28)
	_plane("stone",Vector2(0,140),Vector2(1080,620),-26)
	_plane("stone",Vector2(0,570),Vector2(550,300),-25)
	for data in BUILDINGS:
		_building(data[0],data[1],data[2],data[3])
	_prop("fountain",Vector2(0,40),160.0,54)
	for p in [Vector2(-320,110),Vector2(300,110),Vector2(-365,460),Vector2(370,460)]:
		_prop("lantern",p,155.0,12)
		_light(p+Vector2(18,-120),Color(1,.67,.30),1.05,420)
	for p in [Vector2(-950,-130),Vector2(980,-130),Vector2(-1020,330),Vector2(1050,340),Vector2(-460,-410),Vector2(470,-430),Vector2(-1100,680),Vector2(1070,730)]:
		_prop("tree",p,360.0,38)
	for p in [Vector2(-380,-70),Vector2(850,520),Vector2(-860,500),Vector2(230,690)]:
		_prop("crates",p,90,28)
	_puddle(Vector2(-155,220),Vector2(130,52))
	_puddle(Vector2(315,290),Vector2(85,38))
	_puddle(Vector2(-390,370),Vector2(80,30))
	_boundary()

func _material(kind: String, water: bool=false) -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=SURFACE
	for suffix in ["normal","ao","roughness"]:
		mat.set_shader_parameter(suffix+"_map",load("res://VISUAL_KIT/assets/terrain/"+kind+"_"+suffix+".png"))
	mat.set_shader_parameter("water",water)
	mat.set_shader_parameter("roughness",.9 if kind=="grass" else .72)
	if climate:
		climate.register_material(mat)
	floor_materials.append(mat)
	return mat

func _plane(kind: String, origin: Vector2, radius: Vector2, depth: int) -> Polygon2D:
	var p:=Polygon2D.new()
	p.polygon=PackedVector2Array([Vector2(-radius.x,0),Vector2(0,-radius.y),Vector2(radius.x,0),Vector2(0,radius.y)])
	var repeat_size: float=radius.x*3.7
	p.uv=PackedVector2Array([Vector2(0,0),Vector2(repeat_size,0),Vector2(repeat_size,repeat_size),Vector2(0,repeat_size)])
	p.texture=load("res://VISUAL_KIT/assets/terrain/"+kind+".png")
	p.texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
	p.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	p.material=_material(kind)
	p.position=origin
	p.z_index=depth
	add_child(p)
	return p

func _building(kind: String, title: String, pos: Vector2, width: float) -> void:
	var root:=Node2D.new()
	root.position=pos
	root.name=kind.capitalize()
	actors.add_child(root)
	var sprite:=Sprite2D.new()
	sprite.texture=load("res://VISUAL_KIT/assets/buildings/"+kind+".png")
	var factor: float=width/sprite.texture.get_width()
	sprite.scale=Vector2.ONE*factor
	sprite.position=Vector2(0,-sprite.texture.get_height()*factor*.5+8*factor)
	root.add_child(sprite)
	var footprint:=PackedVector2Array([Vector2(-width*.33,-width*.15),Vector2(-width*.02,-width*.31),Vector2(width*.33,-width*.14),Vector2(width*.04,-8)])
	_collision(root,footprint)
	var door_pos: Vector2=pos+Vector2(-width*.13,30)
	doors.append({"kind":kind,"title":title,"position":door_pos})
	_light(pos+Vector2(-width*.15,-90),Color(1,.60,.25),.6,310)
	var occluder:=LightOccluder2D.new()
	var shape:=OccluderPolygon2D.new()
	shape.polygon=footprint
	occluder.occluder=shape
	occluder.light_mask=1
	root.add_child(occluder)

func _prop(kind: String,pos: Vector2,height: float,radius: float) -> Node2D:
	var root:=Node2D.new()
	root.position=pos
	actors.add_child(root)
	var sprite:=Sprite2D.new()
	sprite.texture=load("res://VISUAL_KIT/assets/props/"+kind+".png")
	var factor: float=height/sprite.texture.get_height()
	sprite.scale=Vector2.ONE*factor
	sprite.position.y=-height*.5+8*factor
	root.add_child(sprite)
	var body:=StaticBody2D.new()
	var collision:=CollisionShape2D.new()
	var shape:=CircleShape2D.new()
	shape.radius=radius
	collision.shape=shape
	collision.position.y=-radius*.35
	body.add_child(collision)
	root.add_child(body)
	var occluder:=LightOccluder2D.new()
	var poly:=OccluderPolygon2D.new()
	poly.polygon=PackedVector2Array([Vector2(-radius,-radius*.5),Vector2(0,-radius),Vector2(radius,-radius*.5),Vector2(0,0)])
	occluder.occluder=poly
	root.add_child(occluder)
	return root

func _collision(parent: Node2D, points: PackedVector2Array) -> void:
	var body:=StaticBody2D.new()
	var polygon:=CollisionPolygon2D.new()
	polygon.polygon=points
	body.add_child(polygon)
	parent.add_child(body)

func _light(pos: Vector2, color: Color, power: float, radius: float) -> void:
	var light:=PointLight2D.new()
	var gradient:=Gradient.new()
	gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.5),Color(1,1,1,0)])
	gradient.offsets=PackedFloat32Array([0,.35,1])
	var texture:=GradientTexture2D.new()
	texture.gradient=gradient
	texture.width=256
	texture.height=256
	texture.fill=GradientTexture2D.FILL_RADIAL
	texture.fill_from=Vector2(.5,.5)
	texture.fill_to=Vector2(1,.5)
	light.texture=texture
	light.texture_scale=radius/256.0
	light.position=pos
	light.color=color
	light.energy=power
	light.height=45
	light.shadow_enabled=true
	light.shadow_filter=Light2D.SHADOW_FILTER_PCF5
	light.shadow_filter_smooth=2.0
	light.shadow_color=Color(.02,.025,.04,.45)
	light.set_meta("base_energy",power)
	light.add_to_group("visual_lights")
	add_child(light)

func _puddle(pos: Vector2,radius: Vector2) -> void:
	var p:=Polygon2D.new()
	var points:=PackedVector2Array()
	var uv:=PackedVector2Array()
	for i in range(20):
		var angle: float=TAU*i/20.0
		var v:=Vector2(cos(angle),sin(angle))
		var edge: float=1.0+sin(angle*5)*.12
		points.append(v*radius*edge)
		uv.append((v+Vector2.ONE)*128)
	p.polygon=points
	p.uv=uv
	p.texture=load("res://VISUAL_KIT/assets/terrain/stone.png")
	p.material=_material("stone",true)
	p.position=pos
	p.z_index=-24
	add_child(p)

func _boundary() -> void:
	var points:=PackedVector2Array([Vector2(-1250,-430),Vector2(0,-1020),Vector2(1250,-430),Vector2(1250,760),Vector2(0,1120),Vector2(-1250,760)])
	for i in points.size():
		var body:=StaticBody2D.new()
		var collision:=CollisionShape2D.new()
		var line:=SegmentShape2D.new()
		line.a=points[i]
		line.b=points[(i+1)%points.size()]
		collision.shape=line
		body.add_child(collision)
		add_child(body)
