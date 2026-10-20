extends RefCounted
## V0.6 - one source of truth for precipitation, wind, temperature and surfaces.
## All rates use in-game minutes; no real-time or frame-rate dependence.
var rain: float = 0.0
var snowfall: float = 0.0
var wind: float = 0.0
var wind_direction: float = 0.0
var fog: float = 0.0
var clouds: float = 0.0
var wetness: float = 0.0
var snow_cover: float = 0.0
var temperature: float = 12.0
var elapsed_minutes: float = 0.0
var rain_remaining: float = 0.0

func set_rain_override(until: float, now: float = 0.0) -> void:
	rain_remaining = maxf(0,until-now)
	if rain_remaining > 0: rain = 0.8

func initialize(day: int, season: String, condition: String) -> void:
	var target: Dictionary = _targets(day, season, condition)
	rain = float(target["rain"])
	snowfall = float(target["snowfall"])
	wind = float(target["wind"])
	wind_direction = float(target["direction"])
	fog = float(target["fog"])
	clouds = float(target["clouds"])
	temperature = float(target["temperature"])
	wetness = 0.0
	snow_cover = 0.0
	elapsed_minutes = 0.0
	rain_remaining = 0.0

func advance(minutes: float, day: int, season: String, condition: String) -> void:
	if minutes <= 0.0:
		return
	# Limit target interpolation to stable hourly increments on long skips.
	var remaining: float = minutes
	while remaining > 0.0001:
		var dt: float = minf(remaining, 60.0)
		_step(dt, day, season, condition)
		remaining -= dt

func _step(dt: float, day: int, season: String, condition: String) -> void:
	elapsed_minutes += dt
	var target: Dictionary = _targets(day, season, condition)
	var transition: float = 1.0 - exp(-dt / 22.0)
	if rain_remaining > 0:
		target.rain = 0.8
		target.clouds = 0.9
		rain_remaining = maxf(0,rain_remaining-dt)
	rain = lerpf(rain, float(target["rain"]), transition)
	snowfall = lerpf(snowfall, float(target["snowfall"]), transition)
	fog = lerpf(fog, float(target["fog"]), transition)
	clouds = lerpf(clouds, float(target["clouds"]), transition)
	temperature = lerpf(temperature, float(target["temperature"]), 1.0 - exp(-dt/90.0))
	var gust: float = 0.10 * sin(elapsed_minutes * 0.037 + float(day)) + 0.06 * sin(elapsed_minutes * 0.12)
	wind = clampf(lerpf(wind,float(target["wind"]),transition)+gust*transition,0.0,1.0)
	wind_direction = lerp_angle(wind_direction,float(target["direction"]),1.0-exp(-dt/70.0))
	# Wet surfaces dry after the storm instead of resetting at midnight.
	var precipitation: float = rain * dt * 0.0055
	var evaporation: float = dt * (0.0013 + maxf(0.0,temperature)/16000.0 + wind * 0.0015)
	wetness = clampf(wetness + precipitation - evaporation * (1.0 - rain * 0.55),0.0,1.0)
	# Snow persists in winter, melts if temperatures rise, and rain accelerates melt.
	var accumulation: float = snowfall * dt * 0.0040
	var melt: float = dt * (maxf(0.0,temperature) * 0.00030 + rain * 0.00065)
	snow_cover = clampf(snow_cover + accumulation - melt,0.0,1.0)
	if snow_cover > 0.0:
		wetness = maxf(wetness,minf(0.35,snow_cover*0.33))

func _targets(day: int, season: String, condition: String) -> Dictionary:
	var rough: float = float(posmod(day*37 + day*day*11,17))/16.0
	var base_wind: float = 0.16 + rough * 0.35
	var target_rain: float = 0.0
	var target_snow: float = 0.0
	var target_fog: float = 0.0
	var target_cloud: float = 0.08
	match condition:
		"Bulutlu":
			target_cloud = 0.58
		"Yağmurlu":
			target_cloud = 0.88
			target_rain = 0.30 + 0.53 * rough
			base_wind += 0.13
		"Fırtına":
			target_cloud = 1.0
			target_rain = 0.79 + 0.18 * rough
			base_wind = 0.72 + 0.25 * rough
		"Sis":
			target_cloud = 0.48
			target_fog = 0.55 + 0.30 * rough
			base_wind *= 0.35
		"Kar":
			target_cloud = 0.78
			target_snow = 0.32 + 0.45 * rough
		"Kar fırtınası":
			target_cloud = 1.0
			target_snow = 0.81 + 0.17 * rough
			base_wind = 0.75 + 0.22 * rough
		"Soğuk":
			target_cloud = 0.36
	if season != "Kış":
		target_snow = 0.0
	var seasonal_temp: float = 15.0
	match season:
		"İlkbahar": seasonal_temp = 11.0
		"Yaz": seasonal_temp = 27.0
		"Sonbahar": seasonal_temp = 9.0
		"Kış": seasonal_temp = -5.0
	var temperature_target: float = seasonal_temp - target_cloud * 3.0
	return {"rain":target_rain,"snowfall":target_snow,"wind":clampf(base_wind,0.0,1.0),
		"direction":float(posmod(day*41,360))*PI/180.0,
		"fog":target_fog,"clouds":target_cloud,"temperature":temperature_target}

func snapshot() -> Dictionary:
	return {"rain":rain,"snowfall":snowfall,"wind":wind,"wind_direction":wind_direction,
		"fog":fog,"clouds":clouds,"wetness":wetness,"snow_cover":snow_cover,
		"temperature":temperature,"elapsed_minutes":elapsed_minutes,"rain_remaining":rain_remaining}

func restore(data: Dictionary, day: int, season: String, condition: String) -> void:
	if data.is_empty():
		initialize(day,season,condition)
		return
	rain = clampf(float(data.get("rain",0.0)),0.0,1.0)
	snowfall = clampf(float(data.get("snowfall",0.0)),0.0,1.0)
	wind = clampf(float(data.get("wind",0.2)),0.0,1.0)
	wind_direction = float(data.get("wind_direction",0.0))
	fog = clampf(float(data.get("fog",0.0)),0.0,1.0)
	clouds = clampf(float(data.get("clouds",0.0)),0.0,1.0)
	wetness = clampf(float(data.get("wetness",0.0)),0.0,1.0)
	snow_cover = clampf(float(data.get("snow_cover",0.0)),0.0,1.0)
	temperature = float(data.get("temperature",12.0))
	elapsed_minutes = maxf(0.0,float(data.get("elapsed_minutes",0.0)))
	rain_remaining = maxf(0.0,float(data.get("rain_remaining",0.0)))
