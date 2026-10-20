extends Node2D
## 2D CanvasItem lighting, height-map relief and particle climate.
signal environment_changed(hour: float, weather: String, season: int)
const WEATHER := ["clear","rain","snow","fog","storm"]
var hour: float = 14.0
var weather: String = "clear"
var season: int = 2
var wetness: float = 0.0
var snow_amount: float = 0.0
var indoors: bool = false
var ambient: CanvasModulate
var sunlight: DirectionalLight2D
var rain: CPUParticles2D
var snow: CPUParticles2D
var atmosphere: ShaderMaterial
var materials: Array[ShaderMaterial] = []
var elapsed: float = 0.0
var flash: float = 0.0
var storm_timer: float = 6.0

func _ready() -> void:
	ambient=CanvasModulate.new()
	add_child(ambient)
	sunlight=DirectionalLight2D.new()
	sunlight.rotation=-0.65
	sunlight.shadow_enabled=true
	sunlight.shadow_filter=Light2D.SHADOW_FILTER_PCF5
	sunlight.shadow_filter_smooth=2.0
	sunlight.shadow_color=Color(.025,.04,.07,.35)
	sunlight.height=1.2
	add_child(sunlight)
	rain=_precipitation(false)
	snow=_precipitation(true)
	var layer:=CanvasLayer.new()
	layer.layer=3
	add_child(layer)
	var overlay:=ColorRect.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	atmosphere=ShaderMaterial.new()
	atmosphere.shader=preload("res://VISUAL_KIT/shaders/atmosphere.gdshader")
	overlay.material=atmosphere
	layer.add_child(overlay)
	_update_environment()

func _precipitation(is_snow: bool) -> CPUParticles2D:
	var p:=CPUParticles2D.new()
	p.name="Snow" if is_snow else "Rain"
	p.emitting=false
	p.amount=350 if is_snow else 850
	p.lifetime=6.0 if is_snow else 1.6
	p.preprocess=1.0
	p.local_coords=false
	p.emission_shape=CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents=Vector2(1200,700)
	p.direction=Vector2(.18,1.0) if is_snow else Vector2(-.3,1.0)
	p.spread=12.0 if is_snow else 2.0
	p.gravity=Vector2(5,9) if is_snow else Vector2(0,70)
	p.initial_velocity_min=25 if is_snow else 560
	p.initial_velocity_max=65 if is_snow else 800
	p.scale_amount_min=1.0
	p.scale_amount_max=2.3 if is_snow else 1.1
	p.color=Color(.86,.92,1,.7) if is_snow else Color(.65,.81,.92,.34)
	var gradient:=Gradient.new()
	gradient.colors=PackedColorArray([Color(1,1,1,0),Color.WHITE,Color(1,1,1,0)])
	gradient.offsets=PackedFloat32Array([0,.5,1])
	var tex:=GradientTexture2D.new()
	tex.gradient=gradient
	tex.width=4 if is_snow else 2
	tex.height=4 if is_snow else 21
	tex.fill_from=Vector2(0,0)
	tex.fill_to=Vector2(0,1)
	p.texture=tex
	p.z_index=100
	add_child(p)
	return p

func register_material(mat: ShaderMaterial) -> void:
	if not materials.has(mat):
		materials.append(mat)
	_apply_material(mat)

func set_time(value: float) -> void:
	hour=fposmod(value,24.0)
	_update_environment()

func set_weather(value: String) -> void:
	if not WEATHER.has(value):
		return
	weather=value
	_update_environment()

func set_season(value: int) -> void:
	season=clampi(value,0,3)
	_update_environment()

func set_indoor(value: bool) -> void:
	indoors=value
	_update_environment()

func follow_camera(pos: Vector2) -> void:
	if not is_instance_valid(rain):
		return
	rain.global_position=pos
	snow.global_position=pos
	atmosphere.set_shader_parameter("drift",pos*.0003)

func _update_environment() -> void:
	wetness=1.0 if weather in ["rain","storm"] else .2
	snow_amount=.8 if season==3 else (0.5 if weather=="snow" else 0.0)
	if not is_instance_valid(ambient):
		return
	var daylight: float=clampf(sin((hour-6.0)/12.0*PI),0.0,1.0)
	ambient.color=Color(.30,.34,.46).lerp(Color(.84,.86,.82),daylight)
	if hour>16 and hour<20:
		ambient.color=ambient.color.lerp(Color(.83,.67,.51),.2)
	if weather=="storm":
		ambient.color=ambient.color.darkened(.2)
	if indoors:
		ambient.color=Color(.50,.45,.38)
	sunlight.enabled=not indoors
	sunlight.energy=.13+daylight*.22
	sunlight.color=Color(.65,.73,.96).lerp(Color(1,.89,.69),daylight)
	rain.emitting=not indoors and weather in ["rain","storm"]
	snow.emitting=not indoors and weather=="snow"
	rain.visible=not indoors
	snow.visible=not indoors
	atmosphere.set_shader_parameter("fog_amount",0.03 if indoors else (.48 if weather=="fog" else (.20 if weather=="storm" else .055)))
	for mat in materials:
		_apply_material(mat)
	environment_changed.emit(hour,weather,season)

func _apply_material(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("wetness",0.0 if indoors else wetness)
	mat.set_shader_parameter("snow_amount",0.0 if indoors else snow_amount)
	var tints: Array[Color]=[Color(.95,1,.90),Color(1,1,.95),Color(1,.89,.70),Color(.89,.93,1)]
	mat.set_shader_parameter("season_tint",Color.WHITE if indoors else tints[season])

func _process(delta: float) -> void:
	elapsed+=delta
	flash=move_toward(flash,0.0,delta*2.5)
	storm_timer-=delta
	if weather=="storm" and not indoors and storm_timer<=0:
		flash=.85
		storm_timer=randf_range(5,11)
	if atmosphere:
		atmosphere.set_shader_parameter("flash",flash)
	for light in get_tree().get_nodes_in_group("visual_lights"):
		if light is PointLight2D:
			var base: float=light.get_meta("base_energy",.85)
			light.energy=base*(.96+sin(elapsed*6.3+light.get_instance_id())*.035+sin(elapsed*13.1)*.015)
