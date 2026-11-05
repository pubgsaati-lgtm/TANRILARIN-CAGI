extends Node2D
var game
var panel_weather := "auto"
var pending_tea := false
var elapsed := 0.0
var signature := ""
var settings: Dictionary={}
static func read_settings() -> Dictionary:
	var fallback: Dictionary={"schema_version":1,"hour":10,"gold":200,"visitors":0,"weather":"auto","show_targets":false}
	var parsed=JSON.parse_string(FileAccess.get_file_as_string("res://content/living/playtest.json"))
	if not parsed is Dictionary or parsed.get("schema_version")!=1: return fallback
	for key in ["hour","gold","visitors"]:
		var value=parsed.get(key)
		if not (value is int or value is float) or not is_finite(float(value)) or int(value)!=float(value) or float(value)<0 or float(value)>{"hour":23,"gold":100000,"visitors":10}[key]: return fallback
	if parsed.get("weather") not in ["auto","clear","rain"] or not parsed.get("show_targets") is bool: return fallback
	if parsed.has("command") and parsed.command not in ["none","tea"]: return fallback
	if parsed.has("command_id"):
		var nonce=parsed.command_id
		if not (nonce is int or nonce is float) or not is_finite(float(nonce)) or float(nonce)<0 or float(nonce)!=floorf(float(nonce)) or float(nonce)>9007199254740991: return fallback
	return parsed
func set_panel_hour(hour: int) -> void:
	var forward := fposmod(float(clampi(hour,0,23))*60.0-float(game.minute),1440.0)
	if forward>0: game._advance_time(forward)
	game.v07_home.queue_redraw()

func set_panel_weather(value: String) -> void:
	if value in ["auto","clear","cloudy","rain","snow","fog"]: panel_weather=value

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
	if int(next.get("command_id",0))!=int(settings.get("command_id",0)) and next.get("command","")=="tea": pending_tea=true
	settings=next
	signature=raw
	preload("res://scripts/life/TestTargetOverlay.gd").enabled=bool(settings.show_targets)
func _process(delta: float) -> void:
	elapsed+=delta
	if elapsed>=0.5: elapsed=0; apply_settings()
	if settings.is_empty(): return
	if pending_tea and game.inside_home:
		var life=game.life
		if not life.lodge.is_lodge(): game._toast("Çay testi için bir dergâh aç."); pending_tea=false
		elif not life.lodge.workers().is_empty():
			pending_tea=false
			for id in life.lodge.audience():
				var person=life.requests.npc(id)
				person.data.life_thirst=60; person.data.drink_preference="tea"
			life.lodge.room().fuel=maxi(2,int(life.lodge.room().fuel))
			game.omens.rules.set_amount("food.water",30)
			game.omens.rules.set_amount("core.herb",30)
			game._toast(life.lodge.assign_job(int(life.lodge.workers()[0]),"tea").reason)

	var weather: String = str(settings.weather) if panel_weather=="auto" else panel_weather
	if panel_weather!="auto":
		game.climate.rain=1.0 if weather=="rain" else 0.0
		game.climate.snowfall=1.0 if weather=="snow" else 0.0
		game.climate.fog=0.8 if weather=="fog" else 0.0
		game.climate.clouds=0.85 if weather in ["cloudy","rain","snow"] else 0.0
		game.climate.rain_remaining=0
	if weather=="rain": game.climate.set_rain_override(10,0)
	elif weather=="clear": game.climate.rain_remaining=0; game.climate.rain=0; game.climate.snowfall=0
	queue_redraw()
func _draw() -> void:
	if not preload("res://scripts/life/TestTargetOverlay.gd").enabled or game.inside_home: return
	for person in game.villagers:
		if person.visible: draw_line(to_local(person.global_position),to_local(person.get_parent().to_global(person.destination)),Color(0.3,1,0.7,0.7),2)
