extends RefCounted

static func defaults(now: float = 0.0) -> Dictionary:
	return {"version":1,"last_at":maxf(0,now),"people":{},"homes":{},"player":person(),"last_death":-1.0}

static func person() -> Dictionary:
	return {"cold":0.0,"wet":0.0,"warning_at":-1.0,"temperature":12.0,"hardship":0.0,"aid_at":-1.0,"shelter":"","last_day":-1}

static func number(value: Variant, low: float, high: float) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value)>=low and float(value)<=high

static func validate(data: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	if data.is_empty(): return errors # Legacy saves initialize on first use.
	if data.get("version")!=1 or not number(data.get("last_at"),0,1e12) or not number(data.get("last_death"),-1,1e12): errors.append("Mevsim kayıt zamanı geçersiz.")
	if not data.get("people") is Dictionary or not data.get("homes") is Dictionary or not data.get("player") is Dictionary:
		errors.append("Mevsim kayıt alanları geçersiz.")
		return errors
	var subjects: Array = data.people.values()+[data.player]
	for entry in subjects:
		if not entry is Dictionary:
			errors.append("Isınma kaydı geçersiz.")
			continue
		if not number(entry.get("cold_damage",0.0),0,1): errors.append("Soğuk hasarı birikimi geçersiz.")
		for key in ["cold","wet","hardship"]:
			if not number(entry.get(key),0,100000): errors.append("Isınma alanı geçersiz: "+key)
		for key in ["warning_at","aid_at","last_day"]:
			if not number(entry.get(key),-1,1e12): errors.append("Mevsim zaman alanı geçersiz: "+key)
		if not number(entry.get("temperature"),-100,100) or not entry.get("shelter") is String: errors.append("Barınak kaydı geçersiz.")
	for home in data.homes.values():
		if not home is Dictionary or not number(home.get("heated_until"),0,1e12): errors.append("Ocak kaydı geçersiz.")
	return errors
