extends RefCounted
const WEATHER := {"Açık":"clear", "Soğuk":"clear", "Bulutlu":"clear", "Yağmurlu":"rain", "Kar":"snow", "Sis":"fog", "Fırtına":"storm", "Kar fırtınası":"snow"}
const SEASONS := ["İlkbahar", "Yaz", "Sonbahar", "Kış"]
var _view: Node
func bind_view(view: Node) -> bool:
	if view == null: return false
	for method in ["set_time", "set_weather", "set_season"]:
		if not view.has_method(method): return false
	_view = view
	return true
func sync_snapshot(snapshot: Dictionary) -> void:
	if not is_instance_valid(_view): return
	if snapshot.has("minute"): _view.call("set_time", fposmod(float(snapshot["minute"]) / 60.0, 24.0))
	if snapshot.has("weather") and WEATHER.has(str(snapshot["weather"])):
		_view.call("set_weather", WEATHER[str(snapshot["weather"])])
	if snapshot.has("season") and str(snapshot["season"]) in SEASONS:
		_view.call("set_season", SEASONS.find(str(snapshot["season"])))
	elif snapshot.has("day"):
		_view.call("set_season", posmod(int((int(snapshot["day"]) - 1) / 90.0), 4))
func sync_host(host: Object) -> void:
	if not is_instance_valid(host): return
	var snapshot := {}
	for property in host.get_property_list():
		var key := str(property.name)
		if key in ["minute", "weather", "season", "day"]: snapshot[key] = host.get(key)
	sync_snapshot(snapshot)
