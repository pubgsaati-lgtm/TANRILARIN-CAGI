extends "res://scripts/life/LifeService.gd"
var active := false

func next_alarm() -> float:
	var alarm := INF
	for meeting in state.data.meetings.values():
		if meeting.region != state.data.region_id or meeting.status != "scheduled": continue
		if float(meeting.starts_at)>state.now(): alarm = minf(alarm,float(meeting.starts_at)-30)
	return alarm

func hours(duration: Variant, alarm: bool = true) -> Dictionary:
	if not (duration is int or duration is float) or not is_finite(float(duration)) or float(duration)<1 or float(duration)>24: return result(false,"1–24 saat arasında bir süre seç.")
	return sleep_minutes(float(duration)*60,alarm)

func until_clock(clock: String, alarm: bool = true) -> Dictionary:
	var parts := clock.split(":")
	if parts.size()!=2 or not parts[0].is_valid_int() or not parts[1].is_valid_int(): return result(false,"Saat HH:MM biçiminde olmalı.")
	var hour := int(parts[0])
	var minute := int(parts[1])
	if hour<0 or hour>23 or minute<0 or minute>59: return result(false,"Geçerli saat seç.")
	var duration := fposmod(hour*60+minute-fposmod(state.now(),1440),1440)
	if duration<0.001: duration = 1440
	return sleep_minutes(duration,alarm)

func sleep_minutes(duration: float, alarm: bool) -> Dictionary:
	if not is_finite(duration) or duration<=0 or duration>1440: return result(false,"Uyku süresi geçersiz.")
	if not game.inside_home or not life.visits.active_id.is_empty() or not life.properties.can_enter(life.home_id) or busy(): return result(false,"Güvenli evinde, işin bitince uyuyabilirsin.")
	var start: float = state.now()
	var end: float = start+duration
	if alarm: end = minf(end,next_alarm())
	if end<=start: return result(false,"Toplantın yaklaşıyor; alarm uyumamanı öneriyor.")
	active = true
	game._advance_time(end-start)
	active = false
	var elapsed: float = state.now()-start
	if elapsed<=0: return result(false,"Zaman ilerlemedi.")
	if not game.game_over:
		game.stamina = mini(100,game.stamina+int(elapsed/4.8))
		game.player_hp = mini(100,game.player_hp+int(elapsed/19.2))
		game.mana = mini(100,game.mana+int(elapsed/19.2))
	var message := "%.0f dakika uyudun. Açlık, işler ve köy zamanı ilerledi." % elapsed
	if elapsed<duration: message += " Alarm veya bir olay uykuyu kesti."
	if game.game_over: message = "Uyku sırasında yaşamını yitirdin."
	game._toast(message)
	if not game.game_over: life.mystery.after_sleep(elapsed)
	return {"ok":true,"reason":message,"elapsed":elapsed}
