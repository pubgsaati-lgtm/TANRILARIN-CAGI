extends RefCounted
## V0.6 continuous solar color with longer summer / shorter winter days.
const NIGHT := Color(0.31, 0.38, 0.54)
const PREDAWN := Color(0.49, 0.49, 0.58)
const DAWN := Color(0.94, 0.65, 0.50)
const DAY := Color(1.0, 0.97, 0.91)
const DUSK := Color(0.96, 0.58, 0.40)

static func sample(hour: float, season: String, clouds: float) -> Dictionary:
	var sunrise: float = 6.0
	var sunset: float = 19.0
	match season:
		"Yaz":
			sunrise = 5.0
			sunset = 20.4
		"İlkbahar":
			sunrise = 6.0
			sunset = 19.3
		"Sonbahar":
			sunrise = 6.8
			sunset = 18.1
		"Kış":
			sunrise = 7.6
			sunset = 17.2
	var points: Array = [
		[0.0, NIGHT],
		[sunrise-1.0, NIGHT],
		[sunrise-0.25, PREDAWN],
		[sunrise+0.70, DAWN],
		[sunrise+2.0, DAY],
		[sunset-2.0, DAY],
		[sunset-0.25, DUSK],
		[sunset+0.75, PREDAWN],
		[sunset+1.70, NIGHT],
		[24.0, NIGHT]
	]
	var tone: Color = NIGHT
	for i in range(points.size()-1):
		var a: Array = points[i]
		var b: Array = points[i+1]
		if hour < float(a[0]) or hour > float(b[0]):
			continue
		var alpha: float = clampf((hour-float(a[0]))/maxf(0.001,float(b[0])-float(a[0])),0.0,1.0)
		alpha = alpha*alpha*(3.0-2.0*alpha)
		tone = (a[1] as Color).lerp(b[1] as Color,alpha)
		break
	var cloudy: float = clampf(clouds,0.0,1.0)
	tone = tone.lerp(Color(0.53,0.57,0.63),cloudy*0.20)
	var daylight: float = clampf((hour-sunrise+0.3)/1.6,0.0,1.0)*clampf((sunset-hour+0.3)/1.6,0.0,1.0)
	var light_strength: float = clampf(1.0-daylight,0.0,1.0)
	return {"tint":tone,"lamps":light_strength,"daylight":daylight,"sunrise":sunrise,"sunset":sunset}
