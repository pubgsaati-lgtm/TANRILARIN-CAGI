extends "res://scripts/life/LifeService.gd"

var definitions: Dictionary = {}
var error := ""
var studying := false

func setup(system) -> void:
	super.setup(system)
	load_catalog("res://content/living/lessons.json")

func load_catalog(path: String) -> bool:
	var parser := JSON.new()
	if not FileAccess.file_exists(path) or parser.parse(FileAccess.get_file_as_string(path))!=OK or not parser.data is Dictionary:
		error = "Ders JSON dosyası okunamadı."
		return false
	var payload: Dictionary = parser.data
	if payload.get("schema_version")!=1 or not payload.get("lessons") is Dictionary or payload.lessons.is_empty():
		error = "Ders kataloğu geçersiz."
		return false
	for key in payload.lessons:
		var entry = payload.lessons[key]
		if not key is String or key.is_empty() or not entry is Dictionary or not entry.get("name") is String or not catalog.integer(entry.get("minutes"),30,180) or not catalog.integer(entry.get("required"),5,100) or not catalog.integer(entry.get("gain"),1,10):
			error = "Ders tanımı geçersiz: "+str(key)
			return false
	definitions = payload.lessons.duplicate(true)
	error = ""
	return true

func data() -> Dictionary:
	var root: Dictionary = life.powers.data()
	if not root.has("teaching"): root.teaching = {"knowledge":{},"studied":{},"taught":0}
	return root.teaching

func study(subject: String) -> Dictionary:
	if not definitions.has(subject) or not game.inside_home or busy() or not life.properties.can_enter(life.home_id): return result(false,"Ders konusu ve evde kitaplık gerekiyor.")
	var has_books := false
	for item in game.v07_home.snapshot():
		if int(item.type)==6: has_books = true
	if not has_books: return result(false,"Evine bir kitaplık yerleştir.")
	if int(data().studied.get(subject,-1))>=game.day: return result(false,"Bugün bu konu üzerinde zaten çalıştın.")
	data().studied[subject] = game.day
	studying = true
	game._advance_time(60)
	studying = false
	if game.game_over: return result(false,"Çalışma tamamlanamadı.")
	var gain:=maxi(1,roundi(5*life.requests.learning_multiplier(life.exploration.data().player)))
	data().knowledge[subject] = mini(100,int(data().knowledge.get(subject,0))+gain)
	return result(true,"Bir saat çalıştın: "+definitions[subject].name+" +%d bilgi." % gain)

func schedule(subject: String, clock: String, days: int, venue: String) -> Dictionary:
	if not definitions.has(subject) or busy() or int(data().knowledge.get(subject,0))<int(definitions[subject].required): return result(false,"Bu dersi verecek bilgiye sahip değilsin.")
	var outcome: Dictionary = life.gatherings.schedule(clock,days,"sohbet",venue,false)
	if not outcome.ok: return outcome
	var meeting: Dictionary = state.data.meetings[outcome.id]
	for identifier in state.data.meetings:
		if identifier==outcome.id: continue
		var other: Dictionary = state.data.meetings[identifier]
		if not other.get("custom",false) or other.status=="finished": continue
		if float(other.starts_at)<float(meeting.starts_at)+int(definitions[subject].minutes) and float(meeting.starts_at)<float(other.starts_at)+float(other.get("duration",120)):
			state.data.meetings.erase(outcome.id)
			return result(false,"Bu saat başka bir etkinliğinle çakışıyor.")
	meeting.lesson = subject
	meeting.lesson_definition = definitions[subject].duplicate(true)
	meeting.duration = int(definitions[subject].minutes)
	meeting.teaching_minutes = 0.0
	meeting.student_minutes = {}
	meeting.lesson_applied = false
	outcome.reason = "Ders planlandı; Vaaz / Takvim ekranından duyur veya haberci gönder."
	return outcome

func present(meeting: Dictionary) -> bool:
	if studying or life.sleeping.active or life.library.occupied or game.game_over: return false
	if meeting.has("lesson"):
		for other in state.data.meetings.values():
			if other.has("worship") and other.status=="gathering" and other.region==state.data.region_id: return false
	return meeting.region==state.data.region_id and ((game.inside_home and life.home_id==meeting.venue) or (not game.inside_home and meeting.venue=="square" and game.player.position.distance_to(life.gatherings.anchor(meeting))<100))

func advance(from: float, to: float) -> void:
	for meeting in state.data.meetings.values():
		if not meeting.has("lesson") or meeting.get("lesson_applied",false): continue
		if meeting.status=="gathering" and present(meeting) and not meeting.attendee_ids.is_empty():
			var duration: float = float(meeting.get("duration",120))
			var overlap := maxf(0,minf(to,float(meeting.starts_at)+duration)-maxf(from,float(meeting.starts_at)))
			meeting.teaching_minutes = minf(duration,float(meeting.teaching_minutes)+overlap)
			if not meeting.has("student_minutes"): meeting.student_minutes = {}
			for identifier in meeting.attendee_ids:
				var key := str(identifier)
				meeting.student_minutes[key] = minf(duration,float(meeting.student_minutes.get(key,0))+overlap)
		if meeting.status!="finished": continue
		meeting.lesson_applied = true
		if meeting.has("cancel_reason") or float(meeting.teaching_minutes)<float(meeting.duration)*0.8 or meeting.attendee_ids.is_empty(): continue
		for identifier in meeting.attendee_ids:
			if float(meeting.get("student_minutes",{}).get(str(identifier),0))<float(meeting.duration)*0.8: continue
			var student: Dictionary = life.regions.profile(meeting.region,int(identifier))
			if student.is_empty() or student.get("dead",false) or int(student.get("age",26))<15: continue
			if not student.has("education"): student.education = {}
			student.education[meeting.lesson] = mini(100,int(student.education.get(meeting.lesson,0))+maxi(1,roundi(float(meeting.lesson_definition.gain)*life.requests.learning_multiplier(student))))
			life.community.remember(student,"lesson:"+str(meeting.starts_at)+":"+meeting.lesson,meeting.lesson_definition.name+" dersinde öğrendim.",2)
			life.events.dispatch("lesson",str(student.get("uid","")),"lesson:"+str(meeting.starts_at)+":"+meeting.lesson)
		data().taught += 1
		game._event(meeting.lesson_definition.name+" dersi tamamlandı.")
