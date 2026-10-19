extends Control
## V0.6: weather particle volume/angle/size responds to actual climate severity.
## Screen-space effects are below HUD buttons and do not intercept input.
var climate: Dictionary = {}
var hour: float = 8.0
var elapsed: float = 0.0
var draw_timer: float = 0.0
var drops: Array[Vector2] = []
var flakes: Array[Vector2] = []
var fog_seeds: Array[Vector2] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1280,720)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 501425
	for i in range(270):
		drops.append(Vector2(rng.randf_range(0,1280),rng.randf_range(0,720)))
	for i in range(210):
		flakes.append(Vector2(rng.randf_range(0,1280),rng.randf_range(0,720)))
	for i in range(11):
		fog_seeds.append(Vector2(rng.randf_range(0,1280),rng.randf_range(0,720)))

func set_climate(new_state: Dictionary, time_hour: float) -> void:
	climate = new_state.duplicate()
	hour = time_hour
	# Also clear particles/grey clouds after precipitation ends.
	queue_redraw()

func set_conditions(_new_weather: String, new_hour: int) -> void:
	# Legacy call kept so V0.5 tests and older code can still invoke it.
	hour = float(new_hour)

func _process(delta: float) -> void:
	if climate.is_empty():
		return
	var rain: float = float(climate.get("rain",0.0))
	var snow: float = float(climate.get("snowfall",0.0))
	var fog: float = float(climate.get("fog",0.0))
	if rain < 0.01 and snow < 0.01 and fog < 0.01:
		return
	elapsed += delta
	draw_timer -= delta
	if draw_timer <= 0.0:
		draw_timer = 0.045
		queue_redraw()

func _draw() -> void:
	if climate.is_empty():
		return
	var rain: float = float(climate.get("rain",0.0))
	var snow: float = float(climate.get("snowfall",0.0))
	var fog: float = float(climate.get("fog",0.0))
	var cloud: float = float(climate.get("clouds",0.0))
	var wind: float = float(climate.get("wind",0.0))
	var direction: float = float(climate.get("wind_direction",0.0))
	if cloud > 0.35:
		draw_rect(Rect2(Vector2.ZERO,size),Color(0.20,0.24,0.26,(cloud-0.35)*0.16))
	if fog > 0.02:
		for i in range(fog_seeds.size()):
			var p: Vector2 = fog_seeds[i]
			var x: float = fposmod(p.x+elapsed*(10+wind*65)*cos(direction),1430.0)-70.0
			var y: float = fposmod(p.y+elapsed*(10+wind*30)*sin(direction),820.0)-50.0
			draw_circle(Vector2(x,y),85+fog*100.0,Color(0.69,0.76,0.76,fog*0.055))
	if rain > 0.01:
		var amount: int = mini(drops.size(),int(rain*240))
		for i in range(amount):
			var p: Vector2 = drops[i]
			var dx: float = (25+wind*330)*cos(direction)
			var dy: float = (25+wind*120)*sin(direction)
			var x: float = fposmod(p.x+elapsed*dx,1320.0)-20.0
			var y: float = fposmod(p.y+elapsed*(260+rain*480+dy),760.0)-20.0
			var slant: float = wind*20.0*cos(direction)
			var length: float = 7.0+rain*18.0
			draw_line(Vector2(x,y),Vector2(x+slant,y+length),Color(0.70,0.82,0.90,0.26+rain*0.40),1.0+rain)
		# Storm lightning is rare and scales with weather intensity.
		if rain > 0.78 and wind > 0.65 and fposmod(elapsed,21.3) < 0.09:
			draw_rect(Rect2(Vector2.ZERO,size),Color(0.92,0.96,1.0,0.29))
	if snow > 0.01:
		var amount_snow: int = mini(flakes.size(),int(snow*180))
		for i in range(amount_snow):
			var p: Vector2 = flakes[i]
			var x: float = fposmod(p.x+elapsed*(15+wind*120)*cos(direction),1300.0)-10.0
			var y: float = fposmod(p.y+elapsed*(30+wind*170),750.0)-10.0
			draw_rect(Rect2(Vector2(x,y),Vector2(2.0+float(i%3),2.0+float(i%3))),Color(0.95,0.97,1.0,0.60+snow*0.34))
