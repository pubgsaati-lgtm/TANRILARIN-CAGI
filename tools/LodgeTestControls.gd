extends Node2D
var game
var elapsed := 0.0
var signature := ""
var settings: Dictionary={}
static func read_settings() -> Dictionary:
	var fallback: Dictionary={"schema_version":1,"hour":10,"gold":200,"visitors":10,"weather":"auto","show_targets":false}
	var parsed=JSON.parse_string(FileAccess.get_file_as_string("res://content/living/playtest.json"))
	if not parsed is Dictionary or parsed.get("schema_version")!=1: return fallback
	for key in ["hour","gold","visitors"]:
		var value=parsed.get(key)
		if not (value is int or value is float) or not is_finite(float(value)) or int(value)!=float(value) or float(value)<0 or float(value)>{"hour":23,"gold":100000,"visitors":10}[key]: return fallback
	if parsed.get("weather") not in ["auto","clear","rain"] or not parsed.get("show_targets") is bool: return fallback
	return parsed
func _ready() -> void:
	var path=ProjectSettings.globalize_path("user://")
	if not ("toolkit-play-" in path or "conversation-play-" in path): set_process(false); return
	apply_settings()
func apply_settings() -> void:
	var next: Dictionary=read_settings()
	var raw=JSON.stringify(next)
	if raw==signature: return
	if settings.is_empty() or next.hour!=settings.hour:
		# Adjust only a fresh isolated fixture; active simulation jumps use normal clock.
		var target: float=float(next.hour)*60
		var forward: float=fposmod(target-float(game.minute),1440)
		if not settings.is_empty() and forward>0: game._advance_time(forward)
		else: game.minute=target
	if settings.is_empty() or next.gold!=settings.gold: game.coins=int(next.gold)
	settings=next
	signature=raw
	preload("res://scripts/life/TestTargetOverlay.gd").enabled=bool(settings.show_targets)
func _process(delta: float) -> void:
	elapsed+=delta
	if elapsed>=0.5: elapsed=0; apply_settings()
	if settings.is_empty(): return
	if settings.weather=="rain": game.climate.set_rain_override(10,0)
	elif settings.weather=="clear": game.climate.rain_remaining=0; game.climate.rain=0; game.climate.snowfall=0
	queue_redraw()
func _draw() -> void:
	if not preload("res://scripts/life/TestTargetOverlay.gd").enabled or game.inside_home: return
	for person in game.villagers:
		if person.visible: draw_line(to_local(person.global_position),to_local(person.get_parent().to_global(person.destination)),Color(0.3,1,0.7,0.7),2)
