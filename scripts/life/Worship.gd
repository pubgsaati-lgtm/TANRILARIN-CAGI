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
	if not catalog.integer(candidate.get("duration"),15,60) or not catalog.integer(candidate.get("ceremony_minutes",60),30,120) or not catalog.integer(candidate.get("wage"),1,10): return false
	for spec in [["travel_lead_minutes",90,30,180],["early_entry_minutes",30,1,60],["entry_interval_minutes",4,1,12],["door_timeout_minutes",12,5,45]]:
		if not catalog.integer(candidate.get(spec[0],spec[1]),spec[2],spec[3]): return false
	if int(candidate.get("travel_lead_minutes",90))<int(candidate.get("early_entry_minutes",30)): return false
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

# Seed a public mosque's schedule without changing ownership or existing choices.
# This is idempotent across boot, load, travel and Toolkit refresh.
func ensure_public_schedule() -> void:
	if config.is_empty(): return
	var venues: Dictionary = data().venues
	for region in ["karakuyu","sile"]:
		var current: String = str(venues.get(region,""))
		if worship_venue(current,region): continue
		venues.erase(region)
		var candidates: Array[String] = []
		for identifier in state.data.properties:
			var property: Dictionary = state.data.properties[identifier]
			if str(property.get("region",""))!=region: continue
			if not property.get("built",false) or int(property.get("damage",0))>0: continue
			if not property.get("public_access",false): continue
			if property.get("building_kind","") not in ["mescit","dergah","tekke"]: continue
			candidates.append(str(identifier))
		candidates.sort()
		if not candidates.is_empty(): venues[region]=candidates[0]
	# Move only unfinished legacy worship; personal meetings are untouched.
	for meeting in state.data.meetings.values():
		if not meeting.has("worship") or meeting.get("status","") not in ["scheduled","gathering"]: continue
		var region: String = str(meeting.get("region",""))
		if worship_venue(str(meeting.get("venue","")),region): continue
		if meeting.get("status","")=="gathering": life.gatherings.release(meeting)
		var destination: String = str(venues.get(region,""))
		if destination.is_empty():
			meeting.status = "finished"
			meeting.cancel_reason = "Eski ibadet alanı kaldırıldı."
		else:
			meeting.venue = destination
			meeting.positions = {}
			meeting.attendee_ids = []
			meeting.status = "scheduled"
	var contract: Dictionary = life.career.data().contract
	if not contract.is_empty() and not worship_venue(str(contract.get("venue","")),str(contract.get("region",""))):
		contract.venue = str(venues.get(str(contract.get("region","")),""))
	realign_pending()
	advance(state.now(),state.now())

# Older saves may hold scheduled worship meetings using the previous shifted hours.
# Update only FUTURE, unstarted worship appointments; preserve active/finished history.
func realign_pending() -> void:
	if config.is_empty(): return
	for meeting in state.data.meetings.values():
		if not meeting is Dictionary or not meeting.has("worship") or meeting.get("status","")!="scheduled": continue
		if float(meeting.get("starts_at",-1))<=state.now(): continue
		if int(meeting.get("schedule_revision",0))>=2: continue
		var index: int = config.names.find(str(meeting.worship))
		if index<0: continue
		var date: int = int(floorf(float(meeting.starts_at)/1440.0))
		var revised: float = float(date*1440+int(config.times[index]))
		if revised<=state.now(): continue # Do not turn future legacy events into past events.
		meeting.starts_at = revised
		meeting.duration = int(config.duration)
		meeting.ceremony_minutes = int(config.ceremony_minutes)
		meeting.schedule_revision = 2
		meeting.notified_ids = []
		meeting.decisions = {}
		for person in life.regions.people(str(meeting.region)):
			if eligible(person):
				meeting.notified_ids.append(int(person.id))

# Worship is not the player's cult. Explicit personal belief may change later.
# Legacy ten villagers use the established alternating fictional character roster.
func eligible(record: Dictionary) -> bool:
	if record.get("dead",false) or int(record.get("age",0))<18: return false
	var gender: String = str(record.get("gender",""))
	var identifier: int = int(record.get("id",-1))
	if gender.is_empty() and identifier>=0 and identifier<10:
		gender = "male" if identifier%2==0 else "female"
	if gender!="male": return false
	var default_belief: bool = identifier>=0 and identifier<10 and identifier%2==0 or str(record.get("belief_stance",""))=="geleneksel"
	return bool(record.get("believes_in_creator",default_belief))

func enable(venue: String) -> Dictionary:
	var valid: bool = worship_venue(venue,state.data.region_id) and life.gatherings.venue_valid(venue)
	if config.is_empty() or not valid: return result(false,"Geçerli ibadet mekânı seç.")
	if data().venues.get(state.data.region_id,"")==venue: return result(false,"Bu mekânın takvimi zaten etkin.")
	if data().venues.has(state.data.region_id): return result(false,"Etkin köy takvimi var; önce mevcut görevleri bitir.")
	if not data().has("explicit_venues"): data().explicit_venues = {}
	data().explicit_venues[state.data.region_id] = true
	data().venues[state.data.region_id] = venue
	advance(state.now(),state.now())
	return result(true,"Beş vakit takvimi açıldı. Köylüler uygunluklarına göre katılır.")

func advance(from: float, to: float) -> void:
	if config.is_empty(): return
	var today := int(floorf(to/1440))
	for region in data().venues:
		if not worship_venue(str(data().venues[region]),str(region)): continue
		for date in [today,today+1]:
			var key: String = str(region)+":"+str(date)
			if data().planned.has(key): continue
			data().planned[key] = true
			var offset: int = int(config.season_offsets[int((date%360)/90)])
			for index in range(5):
				var starts := float(date*1440+int(config.times[index])+offset)
				if starts<=to: continue
				var outcome: Dictionary = life.messages.schedule(region,starts,float(config.duration),true)
				if not outcome.ok: continue
				var meeting: Dictionary = state.data.meetings[outcome.id]
				meeting.merge({"custom":true,"venue":data().venues[region],"kind":"zikir","repeat":false,"decisions":{},"positions":{},"leader_present":false,"rewarded":false,"worship":config.names[index],"duration":int(config.duration),"worship_wage":int(config.wage),"worship_minutes":0.0,"worship_applied":false,"ceremony_minutes":int(config.ceremony_minutes),"schedule_revision":2})
				for person in life.regions.people(region):
					if eligible(person): meeting.notified_ids.append(int(person.id))
	for identifier in state.data.meetings:
		var meeting: Dictionary = state.data.meetings[identifier]
		if not meeting.has("worship") or meeting.get("worship_applied",false): continue
		# Re-evaluate beliefs shortly before departure. Old save slots or new
		# conversions must be able to join the next prayer, not only tomorrow.
		if meeting.status=="scheduled" and float(meeting.starts_at)>to and float(meeting.starts_at)-to<=100.0 and (not meeting.get("attendance_locked",false) or int(meeting.get("attendance_revision",0))<4):
			var index: int = config.names.find(str(meeting.worship))
			var date: int = int(floorf(float(meeting.starts_at)/1440.0))
			if index>=0:
				meeting.notified_ids = []
				for person in life.regions.people(str(meeting.region)):
					if eligible(person):
						meeting.notified_ids.append(int(person.id))
				meeting.attendance_locked = true
				meeting.attendance_revision = 4
		if meeting.status=="gathering" and present(meeting):
			var duration := float(meeting.duration)
			var overlap := maxf(0,minf(to,float(meeting.starts_at)+duration)-maxf(from,float(meeting.starts_at)))
			meeting.worship_minutes = minf(duration,float(meeting.worship_minutes)+overlap)
		if meeting.status!="finished": continue
		meeting.worship_applied = true
		var completed: bool = not meeting.has("cancel_reason") and float(meeting.worship_minutes)>=float(meeting.duration)*0.8
		if completed: life.powers.reward("prayer","worship:"+identifier)
		life.career.duty(meeting,completed)

# Presentation-only: one world minute covers two local ritual minutes.
# Do not accelerate the global simulation, NPC work, or save timestamps.
# A mosque prayer plays at half the normal world-clock rate while the
# player is inside. The 60-minute local ceremony still consumes 30 world minutes.
func interior_time_scale() -> float:
	if not game.inside_home or life.home_id.is_empty() or game.v07_home.current_floor>0: return 1.0
	var now: float = state.now()
	for meeting in state.data.meetings.values():
		if not meeting is Dictionary or not meeting.has("worship"): continue
		if str(meeting.get("status",""))!="gathering" or str(meeting.get("venue",""))!=life.home_id: continue
		var starts: float = float(meeting.get("starts_at",-1.0))
		var ends: float = starts+float(meeting.get("duration",30))
		if now>=starts and now<ends: return 0.5
	return 1.0

func ceremony_clock(meeting: Dictionary, now: float) -> float:
	var start: float = float(meeting.get("starts_at",now))
	var world_minutes: float = maxf(1.0,float(meeting.get("duration",config.get("duration",30))))
	var local_minutes: float = float(meeting.get("ceremony_minutes",config.get("ceremony_minutes",60)))
	return clampf((now-start)/world_minutes*local_minutes,0.0,local_minutes)

func leader_position(venue: String, region: String) -> Vector2:
	return life.zones.center(region,"worship")+Vector2(0,-65) if venue=="square" else Vector2(640,220)

func present(meeting: Dictionary) -> bool:
	if not worship_venue(str(meeting.get("venue","")),str(meeting.get("region",""))): return false
	if game.inside_home and game.v07_home.current_floor>0: return false
	if not life.career.authorized(meeting) or not life.lessons.present(meeting): return false
	var position: Vector2 = game.v07_home.actor_position if game.inside_home else game.player.position
	return position.distance_to(leader_position(meeting.venue,meeting.region))<=65

func leadership_available() -> Dictionary:
	if game.inside_home and game.v07_home.current_floor>0: return result(false,"Cemaate imamlık için alt kattaki ibadet alanına in.")
	if busy() or not game.inside_home: return result(false,"İmamlık için görevli olduğun ibadethaneye gir.")
	var contract: Dictionary = life.career.data().contract
	if contract.is_empty(): return result(false,"Cemaate imamlık için imamlık sözleşmesi gerekiyor.")
	if contract.get("venue","")!=life.home_id or contract.get("region","")!=state.data.region_id: return result(false,"İmamlık sözleşmen bu mekâna ait değil.")
	for meeting in state.data.meetings.values():
		if not meeting.has("worship") or meeting.get("status","")!="gathering" or not life.career.authorized(meeting): continue
		if state.now()<float(meeting.starts_at) or state.now()>=float(meeting.starts_at)+float(meeting.duration): continue
		if game.v07_home.actor_position.distance_to(leader_position(life.home_id,state.data.region_id))>65: return result(false,"Cemaate imamlık için mihrabın önüne yürü.")
		return result(true,"Bu vakitte cemaate imamlık yapabilirsin.")
	return result(false,"Şu anda imamlık yapılabilecek etkin vakit yok.")

func take_position() -> Dictionary:
	var permission: Dictionary = leadership_available()
	if not permission.ok: return permission
	return result(true,"Cemaate imamlık yapıyorsun. Görev boyunca mihrabın önünde uyanık kal.")

func worship_venue(identifier: String, region: String) -> bool:
	if identifier.is_empty() or identifier=="square" or identifier.ends_with(".native_legacy_6"): return false
	var property: Dictionary = state.data.properties.get(identifier,{})
	return property.get("region","")==region and property.get("built",false) and int(property.get("damage",0))==0 and property.get("building_kind","") in ["mescit","dergah","tekke","mosque","worship"]
