extends "res://scripts/life/LifeService.gd"

var config: Dictionary = {}
var error := ""

func setup(system) -> void:
	super.setup(system)
	load_config("res://content/living/worship.json")

func load_config(path: String) -> bool:
	var parser := JSON.new()
	if not FileAccess.file_exists(path) or parser.parse(FileAccess.get_file_as_string(path))!=OK or not parser.data is Dictionary: return false
	var candidate: Dictionary = parser.data
	if candidate.get("schema_version")!=1 or not candidate.get("times") is Array or candidate.times.size()!=5 or not candidate.get("names") is Array or candidate.names.size()!=5 or not candidate.get("season_offsets") is Array or candidate.season_offsets.size()!=4: return false
	if not catalog.integer(candidate.get("duration"),15,45) or not catalog.integer(candidate.get("wage"),1,10): return false
	var previous := -120
	for time in candidate.times:
		if not catalog.integer(time,60,1379) or int(time)-previous<60: return false
		previous = int(time)
	for title in candidate.names:
		if not title is String or title.is_empty(): return false
	for offset in candidate.season_offsets:
		if not catalog.integer(offset,-60,60): return false
	config = candidate.duplicate(true)
	return true

func data() -> Dictionary:
	var root: Dictionary = life.powers.data()
	if not root.has("worship"): root.worship = {"venues":{},"planned":{}}
	return root.worship

func enable(venue: String) -> Dictionary:
	var valid: bool = life.zones.allowed(state.data.region_id,"worship") if venue=="square" else life.gatherings.venue_valid(venue)
	if config.is_empty() or not valid: return result(false,"Geçerli ibadet mekânı seç.")
	if data().venues.get(state.data.region_id,"")==venue: return result(false,"Bu mekânın takvimi zaten etkin.")
	if data().venues.has(state.data.region_id): return result(false,"Etkin köy takvimi var; önce mevcut görevleri bitir.")
	data().venues[state.data.region_id] = venue
	advance(state.now(),state.now())
	return result(true,"Beş vakit takvimi açıldı. Köylüler uygunluklarına göre katılır.")

func advance(from: float, to: float) -> void:
	if config.is_empty(): return
	var today := int(floorf(to/1440))
	for region in data().venues:
		for date in [today,today+1]:
			var key: String = str(region)+":"+str(date)
			if data().planned.has(key): continue
			data().planned[key] = true
			var offset := int(config.season_offsets[int((date%360)/90)])+int(life.blueprint.region(region).get("prayer_offset",0))
			for index in range(5):
				var starts := float(date*1440+int(config.times[index])+offset)
				if starts<=to: continue
				var outcome: Dictionary = life.messages.schedule(region,starts,float(config.duration),true)
				if not outcome.ok: continue
				var meeting: Dictionary = state.data.meetings[outcome.id]
				meeting.merge({"custom":true,"venue":data().venues[region],"kind":"zikir","repeat":false,"decisions":{},"positions":{},"leader_present":false,"rewarded":false,"worship":config.names[index],"duration":int(config.duration),"worship_wage":int(config.wage),"worship_minutes":0.0,"worship_applied":false})
				for person in life.regions.people(region):
					if not person.get("dead",false) and int(person.get("age",26))>=15: meeting.notified_ids.append(int(person.id))
	for identifier in state.data.meetings:
		var meeting: Dictionary = state.data.meetings[identifier]
		if not meeting.has("worship") or meeting.get("worship_applied",false): continue
		if meeting.status=="gathering" and present(meeting):
			var duration := float(meeting.duration)
			var overlap := maxf(0,minf(to,float(meeting.starts_at)+duration)-maxf(from,float(meeting.starts_at)))
			meeting.worship_minutes = minf(duration,float(meeting.worship_minutes)+overlap)
		if meeting.status!="finished": continue
		meeting.worship_applied = true
		var completed: bool = not meeting.has("cancel_reason") and float(meeting.worship_minutes)>=float(meeting.duration)*0.8
		if completed: life.powers.reward("prayer","worship:"+identifier)
		life.career.duty(meeting,completed)

func leader_position(venue: String, region: String) -> Vector2:
	return life.zones.center(region,"worship")+Vector2(0,-65) if venue=="square" else Vector2(640,220)

func present(meeting: Dictionary) -> bool:
	if not life.lessons.present(meeting): return false
	var position: Vector2 = game.v07_home.actor_position if game.inside_home else game.player.position
	return position.distance_to(leader_position(meeting.venue,meeting.region))<=65

func take_position() -> Dictionary:
	if busy() or not game.inside_home or data().venues.get(state.data.region_id,"")!=life.home_id: return result(false,"Takvimi açık ibadethanenin içine gir.")
	var destination := leader_position(life.home_id,state.data.region_id)
	if not game.v07_home.walkable(destination): return result(false,"İmam yerindeki eşyaları önce taşı.")
	game.v07_home.actor_position = destination
	game.v07_home.seated = false
	return result(true,"İmam yerine geçtin. Görev boyunca uyanık ve bu konumda kal.")
