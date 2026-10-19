extends Control
## Deterministic-looking, entirely local 2D weather layer. Sits below HUD controls.
var condition: String = "Açık"
var hour: int = 8
var elapsed: float = 0.0
var redraw_time: float = 0.0
var flakes: Array[Vector2] = []
var drizzle: Array[Vector2] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1280,720)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 501425
	for i in range(160):
		drizzle.append(Vector2(rng.randf_range(0,1280), rng.randf_range(0,720)))
	for i in range(115):
		flakes.append(Vector2(rng.randf_range(0,1280), rng.randf_range(0,720)))

func set_conditions(new_weather: String, new_hour: int) -> void:
	if condition == new_weather and hour == new_hour:
		return
	condition = new_weather
	hour = new_hour
	queue_redraw()

func _process(delta: float) -> void:
	if condition in ["Açık","Soğuk"]:
		return
	elapsed += delta
	redraw_time -= delta
	if redraw_time <= 0.0:
		redraw_time = 0.04
		queue_redraw()

func _draw() -> void:
	if condition == "Açık":
		return
	var clock_night: bool = hour < 6 or hour >= 20
	if condition in ["Bulutlu","Sis","Yağmurlu","Fırtına","Kar fırtınası"]:
		var alpha: float = 0.11 if condition == "Bulutlu" else (0.23 if condition == "Sis" else 0.12)
		draw_rect(Rect2(Vector2.ZERO,size),Color(0.16,0.20,0.24,alpha if not clock_night else alpha * 0.65))
	if condition == "Sis":
		for i in range(9):
			var fog_x: float = fposmod(float(i*183) + elapsed*9.0, 1600.0) - 160.0
			var fog_y: float = float(i*89 % 650)
			draw_circle(Vector2(fog_x, fog_y),120.0,Color(0.73,0.78,0.75,0.09))
	elif condition in ["Yağmurlu","Fırtına"]:
		var storm: bool = condition == "Fırtına"
		var rain_amount: int = 160 if storm else 95
		for i in range(rain_amount):
			var p: Vector2 = drizzle[i]
			var x: float = fposmod(p.x + elapsed*(185.0 if storm else 90.0),1280.0)
			var y: float = fposmod(p.y + elapsed*(490.0 if storm else 350.0),720.0)
			draw_line(Vector2(x,y),Vector2(x-(17.0 if storm else 7.0),y+16),Color(0.67,0.77,0.87,0.57),2.0)
		if storm and fposmod(elapsed,17.0) < 0.10:
			draw_rect(Rect2(Vector2.ZERO,size),Color(0.95,0.98,1.0,0.22))
	elif condition in ["Kar","Kar fırtınası"]:
		var blizzard: bool = condition == "Kar fırtınası"
		for i in range(flakes.size()):
			var p: Vector2 = flakes[i]
			var x: float = fposmod(p.x + elapsed*(94.0 if blizzard else 17.0),1280.0)
			var y: float = fposmod(p.y + elapsed*(108.0 if blizzard else 35.0),720.0)
			draw_rect(Rect2(Vector2(x,y),Vector2(3 if i%3 else 5,3 if i%3 else 5)),Color(0.91,0.96,1.0,0.90))
