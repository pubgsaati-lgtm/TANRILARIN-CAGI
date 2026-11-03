extends "res://scripts/life/LifeService.gd"
## One weather calculation for both walking and timed village travel.
func pace() -> float:
	var rain: float = clampf(float(game.climate.rain),0,1)
	var snow: float = clampf(float(game.climate.snowfall),0,1)
	var wind: float = clampf(float(game.climate.wind),0,1)
	return clampf(1.0-rain*0.18-snow*0.30-wind*maxf(rain,snow)*0.12,0.4,1.0)
func minutes() -> int:
	return ceili(120.0/pace())
func lines() -> Array[String]:
	var bread: int = life.economy.count("food.bread")
	var water: int = life.economy.count("food.water")
	return ["Köyler arası tahmini süre: %d dakika · %s" % [minutes(),"Zemin ve hava yolu yavaşlatıyor" if pace()<0.95 else "Yol açık"],
		"Çantanda %d ekmek, %d su. Kamp çeşmesi yol üzerinde; yiyeceğini yanında taşı." % [bread,water],
		"%s · %.0f °C. Yoldayken açlık, susuzluk ve soğuk etkileri sürer." % [game._season(),life.seasonal.outdoor_temperature()]]
