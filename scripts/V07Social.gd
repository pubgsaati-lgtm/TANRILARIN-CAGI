extends RefCounted
const SACRED := preload("res://scripts/SacredLanguage.gd")
## V0.7 social model: independent citizen decisions, not guaranteed conversions.
static func loyalty_stage(npc: Dictionary) -> String:
	if not bool(npc.get("follower",false)):
		return "Şüpheci" if int(npc.get("doubt",0)) >= 43 else "İlgili"
	var loyalty: int = int(npc.get("loyalty",35))
	if loyalty >= 90:
		return "TAPIYOR"
	if loyalty >= 70:
		return "Âşık / Tutkulu"
	return "Bağlı"

static func sermon_chance(npc: Dictionary, sermon_number: int, fame: int, day: int, rain: float, snow: float, wind: float, season: String, hour: int) -> int:
	if bool(npc.get("dead",false)) or bool(npc.get("inside",false)):
		return 0
	var attendance: float = 6.0 + minf(36.0,float(fame)*0.44)
	attendance += float(npc.get("interest",0))*0.16 + float(npc.get("trust",0))*0.12
	attendance -= float(npc.get("doubt",0))*0.20 + float(npc.get("hostility",0))*0.23
	if bool(npc.get("follower",false)):
		attendance += 26.0
	if int(npc.get("sermons",0)) > 0:
		attendance += minf(12.0,float(npc.get("sermons",0))*2.0)
	if hour < 7 or hour >= 21:
		attendance -= 20.0
	if season == "Kış":
		attendance -= 18.0
	attendance -= rain*65.0 + snow*55.0 + wind*17.0
	if str(npc.get("trait","")) == "meraklı":
		attendance += 11.0
	if str(npc.get("trait","")) == "şüpheci":
		attendance -= 9.0
	if str(npc.get("job","")) == "Çiftçi" and hour >= 9 and hour <= 16:
		attendance -= 13.0
	return clampi(roundi(attendance),0,94)

static func should_attend(npc: Dictionary, sermon_number: int, fame: int, day: int, rain: float, snow: float, wind: float, season: String, hour: int) -> bool:
	var chance: int = sermon_chance(npc,sermon_number,fame,day,rain,snow,wind,season,hour)
	var roll: int = posmod(int(npc.get("id",0))*47+day*23+sermon_number*37+int(npc.get("sermons",0))*13,100)
	return roll < chance

static func brainwash(npc: Dictionary, day: int) -> Dictionary:
	var willpower: int = 23 + int(npc.get("doubt",0))/3 + int(npc.get("hostility",0))/2
	var resolve: int = int(npc.get("trust",0))/2 + int(npc.get("loyalty",25))/2
	var opposition: bool = posmod(day*11+int(npc.get("id",0))*29,100) < clampi(willpower-resolve+25,5,85)
	var change: int = -7 if opposition else 8
	npc["loyalty"] = clampi(int(npc.get("loyalty",25))+change,0,100)
	npc["doubt"] = clampi(int(npc.get("doubt",0))+(7 if opposition else -2),0,100)
	npc["anger"] = clampi(int(npc.get("anger",0))+(4 if opposition else 0),0,100)
	return {"resisted":opposition,"stage":loyalty_stage(npc),"change":change}

static func read_book(npc: Dictionary, text: String, book_id: int) -> Dictionary:
	var mentions: Array[Dictionary] = SACRED.scan(text.substr(0,16000))
	var total: int = 0
	var curiosity_gain: int = 0
	var seen: Dictionary = {}
	for mention in mentions:
		var key: String = str(mention.get("key",""))
		var counted: int = int(seen.get(key,0))
		seen[key] = counted+1
		if counted >= 3:
			continue
		var single: Array[Dictionary] = [mention]
		var reaction: Dictionary = SACRED.evaluate(single,npc)
		var scale: float = (1.0+0.30*float(clampi(int(mention.get("count",1))-1,0,4))) / float(counted+1)
		total += roundi(float(reaction.get("interest",0))*scale)
		curiosity_gain += roundi(float(reaction.get("curiosity",0))*scale)
		npc["trust"] = clampi(int(npc.get("trust",0))+roundi(float(reaction.get("trust",0))*scale),0,100)
		npc["doubt"] = clampi(int(npc.get("doubt",0))+roundi(float(reaction.get("doubt",0))*scale),0,100)
		npc["anger"] = clampi(int(npc.get("anger",0))+roundi(float(reaction.get("anger",0))*scale),0,100)
	var stance: int = 2 if str(npc.get("trait","")) == "meraklı" else ( -3 if str(npc.get("trait","")) == "şüpheci" else 0)
	npc["interest"] = clampi(int(npc.get("interest",0))+clampi(total+stance,-12,15),0,100)
	npc["curiosity"] = clampi(int(npc.get("curiosity",0))+clampi(curiosity_gain,0,15),0,100)
	var memory: Dictionary = npc.get("read_books",{})
	memory[str(book_id)] = true
	npc["read_books"] = memory
	return {"mentions":mentions.size(),"interest":total,"curiosity":curiosity_gain}
