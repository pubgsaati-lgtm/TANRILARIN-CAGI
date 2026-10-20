extends Node2D
## V0.4 environmental pass: pixel-edged footpaths, farm, pond, market, stumps and props.
## Textured ground props; interactive objects are depth sorted by World.
const ROADS: Array = [
	[Vector2(420, 885), Vector2(1050, 870), Vector2(1260, 870), Vector2(1550, 930), Vector2(2110, 920)],
	[Vector2(1250, 340), Vector2(1250, 800), Vector2(1280, 1130), Vector2(1280, 1550)],
	[Vector2(510, 720), Vector2(900, 720), Vector2(1190, 840)],
	[Vector2(1320, 900), Vector2(1690, 730), Vector2(1990, 750)],
	[Vector2(650, 1110), Vector2(935, 1215), Vector2(1275, 1050)],
	[Vector2(1280, 1100), Vector2(1700, 1210), Vector2(2050, 1240)]
]
var winter_mode: bool = false
var wetness: float = 0.0
var snow_cover: float = 0.0
var surface_refresh: float = 0.0

func set_winter(enabled: bool) -> void:
	# Compatibility with older village code; does not instantly create snow.
	winter_mode = enabled

func set_surface_state(wet: float, snow: float, _season: String) -> void:
	var new_wet: float = clampf(wet,0.0,1.0)
	var new_snow: float = clampf(snow,0.0,1.0)
	if absf(new_wet-wetness) < 0.02 and absf(new_snow-snow_cover) < 0.02:
		return
	wetness = new_wet
	snow_cover = new_snow
	queue_redraw()

const PALETTE_DIRT := Color(0.29,0.24,0.17,0.89)
const PATH_EDGE := Color(0.13,0.15,0.11,0.53)
const PATH_CENTER := Color(0.47,0.39,0.27,0.65)

func _ready() -> void:
	# Order is controlled by World.gd: grass first, details second.
	queue_redraw()

func _draw() -> void:
	# Roads/square are textured by MainGround, at the same coordinates.
	for f in [Rect2(1430,1342,286,191),Rect2(1780,1440,232,135)]:
		draw_texture_rect(preload("res://assets/visual/props/farm.png"),f,false)
	draw_texture_rect(preload("res://assets/visual/props/lumber.png"),Rect2(2070,350,180,94),false)
	for center in [Vector2(850,1060),Vector2(2130,1050)]:
		draw_texture_rect(preload("res://assets/visual/props/quarry.png"),Rect2(center-Vector2(30,25),Vector2(60,33)),false)
