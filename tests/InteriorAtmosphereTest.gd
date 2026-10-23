extends SceneTree
const ATMOSPHERE = preload("res://scripts/visual/InteriorAtmosphere.gd")
const EFFECTS = preload("res://scripts/life/InteriorEffects.gd")
class FakeHome extends Control:
	signal home_action(action_name: String, payload: Dictionary)
	var life = null
	var furniture: Array[Dictionary] = []
	func snapshot() -> Array: return furniture.duplicate(true)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var before := AudioServer.bus_count
	var home := FakeHome.new()
	root.add_child(home)
	var atmosphere := ATMOSPHERE.new()
	home.add_child(atmosphere)
	atmosphere.setup(home)
	atmosphere.set_process(false)
	var count := home.get_child_count()
	atmosphere.setup(home)
	assert(home.get_child_count()==count)
	assert(AudioServer.bus_count==before+1)
	assert(atmosphere.player.stream.data.size()==22050*4*2)
	var has_signal := false
	for i in range(0,atmosphere.player.stream.data.size(),200):
		if atmosphere.player.stream.data.decode_s16(i)!=0: has_signal = true
	assert(has_signal,"rain PCM must contain real sound")
	atmosphere.apply_rain(1,false)
	assert(atmosphere.player.playing)
	var outdoor_db: float = atmosphere.player.volume_db
	var outdoor_cutoff: float = atmosphere.filter.cutoff_hz
	atmosphere.apply_rain(1,true)
	assert(atmosphere.player.volume_db<outdoor_db)
	assert(atmosphere.filter.cutoff_hz<outdoor_cutoff)
	atmosphere.apply_rain(0,true)
	assert(not atmosphere.player.playing)
	atmosphere.settings.muffling = 0.35
	atmosphere.save_settings()
	var saved := ConfigFile.new()
	assert(saved.load(ATMOSPHERE.SETTINGS_PATH)==OK)
	assert(is_equal_approx(saved.get_value("audio","muffling"),0.35))
	var candle := {"id":"candle","effect":{"kind":"candle","enabled":true}}
	home.furniture.append(candle)
	assert(EFFECTS.active(candle,false))
	atmosphere.refresh_lamps()
	atmosphere.lamp_list.get_child(0).button_pressed = false
	assert(not EFFECTS.active(candle,false))
	assert(home.snapshot()[0].lamp_on==false)
	home.free()
	await create_timer(0.15).timeout
	assert(AudioServer.bus_count==before)
	print("InteriorAtmosphereTest PASS: audible PCM, dry silence, muffling/gain, persistence, lamp toggle, bounded nodes and bus cleanup")
	quit()
