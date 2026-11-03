extends "res://scripts/life/LifeService.gd"
## Recurring public meals use the existing inn, actual guests and real bread.
func current(day: int = -1) -> Dictionary:
	if day<0: day=game.day
	var season_index: int = posmod(day-1,360)/90
	var names := ["Bahar sofrası","Yaz dayanışması","Hasat sofrası","Kış erzağı buluşması"]
	var day_in_season: int = posmod(day-1,90)
	var active: bool = posmod(day,7)==0 or day_in_season<3
	return {"name":names[season_index],"active":active,"day":day,"hint":"Karakuyu Hanı · 17.00–20.00 · Mevsimin ilk üç günü ve her yedinci gün"}
func summary() -> String:
	var event := current()
	return str(event.name)+(" bugün." if event.active else " için sonraki buluşmayı bekle.")+" "+str(event.hint)
func share() -> Dictionary:
	var event := current()
	if not event.active: return result(false,"Bugün ortak sofra günü değil. "+str(event.hint))
	if state.data.region_id!="karakuyu" or life.visits.active_id!="karakuyu.inn" or not life.chapter.at_point("supper") or busy(): return result(false,"Karakuyu Hanı'ndaki ortak masaya yaklaş.")
	if game.minute<17*60 or game.minute>=20*60: return result(false,"Sofra 17.00–20.00 arasında paylaşılır.")
	var key := "calendar_meal:karakuyu"
	if int(state.data.receipts.get(key,-1))>=game.day: return result(false,"Bugünkü sofraya zaten katkıda bulundun.")
	var guests: Array = life.chapter.room_people()
	if guests.size()<2: return result(false,"En az iki kişi gerçekten hana gelmeli. Biraz bekle.")
	if life.economy.count("food.bread")<guests.size(): return result(false,"Her konuğa bir ekmek gerekiyor: %d ekmek." % guests.size())
	# Commit before advancing time to prevent replay / duplicate rewards.
	state.data.receipts[key]=game.day
	game.omens.rules.set_amount("food.bread",life.economy.count("food.bread")-guests.size())
	for guest in guests:
		var profile: Dictionary = guest.person.data
		profile.life_hunger=maxi(0,int(profile.get("life_hunger",0))-20)
		life.community.remember(profile,"calendar_meal:"+str(game.day),"Handaki ortak sofrada ekmeğini paylaştı.",1)
	life.history.record("calendar_meal:"+str(game.day),str(event.name),"Handa %d kişiyle ekmek paylaşıldı." % guests.size(),"event")
	game._advance_time(20)
	return result(true,"Sofradakiler ekmeği paylaştı; 20 dakika geçti.")
